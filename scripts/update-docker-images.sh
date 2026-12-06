#!/usr/bin/env bash
set -euo pipefail

APP_ROOT="${APP_ROOT:-apps}"
KEEP_VERSIONS="${KEEP_VERSIONS:-6}"

if ! [[ "${KEEP_VERSIONS}" =~ ^[1-9][0-9]*$ ]]; then
  echo "KEEP_VERSIONS must be a positive integer." >&2
  exit 1
fi

replace_image_ref() {
  local compose_file="$1"
  local image="$2"
  local ref="$3"

  python3 - "${compose_file}" "${image}" "${ref}" <<'PY'
import re
import sys

compose_file, image, ref = sys.argv[1:]
pattern = re.compile(r'^(\s*image:\s*)(["\']?)([^"\'\s]+)(["\']?)([ \t]*(?:#.*)?(?:\r?\n)?)$')
lines = []
changed = False

with open(compose_file, encoding="utf-8", newline="") as source:
    for line in source:
        match = pattern.match(line)
        if match is None:
            lines.append(line)
            continue

        current = match.group(3)
        current_image = current.split("@", 1)[0]
        last_component = current_image.rsplit("/", 1)[-1]
        if ":" in last_component:
            current_image = current_image.rsplit(":", 1)[0]
        if current_image != image:
            lines.append(line)
            continue

        image_ref = f"{image}{ref}" if ref.startswith("@") else f"{image}:{ref}"
        lines.append(
            f"{match.group(1)}{match.group(2)}{image_ref}"
            f"{match.group(4)}{match.group(5)}"
        )
        changed = True

if not changed:
    raise SystemExit(f"Could not find image {image!r} in {compose_file}")

with open(compose_file, "w", encoding="utf-8", newline="") as destination:
    destination.writelines(lines)
PY
}

sync_versions() {
  local app_dir="$1"
  local app_meta="${app_dir}/data.yml"
  local floating_version="latest"
  local versions_text
  local temp_file
  local -a version_dirs=()

  [ -f "${app_meta}" ] || return 0

  if [ -d "${app_dir}/latest-alpine" ]; then
    floating_version="latest-alpine"
  fi

  mapfile -t version_dirs < <(
    find "${app_dir}" -mindepth 1 -maxdepth 1 -type d \
      ! -name latest ! -name latest-alpine -printf '%f\n' | sort -V
  )
  versions_text="${floating_version}"
  for version in "${version_dirs[@]}"; do
    versions_text+=$'\n'"${version}"
  done
  temp_file=$(mktemp)

  if ! python3 - "${app_meta}" "${temp_file}" "${versions_text}" <<'PY'
import re
import sys

app_meta, temp_file, versions_text = sys.argv[1:]
with open(app_meta, encoding="utf-8", newline="") as source:
    lines = source.readlines()

additional_indent = None
block_end = len(lines)
for index, line in enumerate(lines):
    match = re.match(r"^([ ]*)additionalProperties:\s*(?:\r?\n)?$", line)
    if match:
        additional_indent = len(match.group(1))
        for next_index in range(index + 1, len(lines)):
            next_line = lines[next_index]
            if not next_line.strip():
                continue
            indent = len(next_line) - len(next_line.lstrip(" "))
            if indent <= additional_indent:
                block_end = next_index
                break
        break

if additional_indent is None:
    raise SystemExit(1)

key_index = None
key_indent = None
for index in range(additional_indent + 1, block_end):
    line = lines[index]
    match = re.match(r"^([ ]*)key:\s*", line)
    if match:
        key_index = index
        key_indent = len(match.group(1))
        break

if key_index is None:
    raise SystemExit(1)

filtered = []
removed_versions = False
for index, line in enumerate(lines):
    match = re.match(r"^([ ]*)versions:\s*(?:\r?\n)?$", line)
    if key_index < index < block_end and match and len(match.group(1)) == key_indent:
        removed_versions = True
        continue

    if removed_versions:
        indent = len(line) - len(line.lstrip(" "))
        if line.strip() and indent > key_indent:
            continue
        removed_versions = False

    filtered.append(line)

new_key_index = None
key_pattern = re.compile(r"^" + re.escape(" " * key_indent) + r"key:\s*")
for index, line in enumerate(filtered):
    if key_pattern.match(line):
        new_key_index = index
        break

if new_key_index is None:
    raise SystemExit(1)

newline = "\r\n" if "\r\n" in "".join(filtered) else "\n"
versions_indent = " " * key_indent
inserted = [f"{versions_indent}versions:{newline}"]
for version in versions_text.splitlines():
    if version:
        inserted.append(f"{versions_indent}  - {version}{newline}")
filtered[new_key_index + 1:new_key_index + 1] = inserted

with open(temp_file, "w", encoding="utf-8", newline="") as destination:
    destination.writelines(filtered)
PY
  then
    rm -f "${temp_file}"
    echo "[${app_dir}] Could not synchronize versions in data.yml." >&2
    return 1
  fi

  mv "${temp_file}" "${app_meta}"
}

cleanup_old_versions() {
  local app_dir="$1"
  local -a old_dirs=()

  mapfile -t old_dirs < <(
    find "${app_dir}" -mindepth 1 -maxdepth 1 -type d \
      ! -name latest ! -name latest-alpine -printf '%p\n' \
      | sort -V \
      | head -n -"${KEEP_VERSIONS}" || true
  )
  for old_dir in "${old_dirs[@]}"; do
    echo "[$(basename "${app_dir}")] Removing old version directory ${old_dir}."
    rm -rf "${old_dir}"
  done
}

ensure_latest() {
  local app_dir="$1"
  local src_dir="$2"
  local image="$3"
  local latest_tag="$4"
  local latest_dir_name="latest"
  local obsolete_dir_name="latest-alpine"

  if [ "${latest_tag}" = "latest-alpine" ] || {
    [ -z "${latest_tag}" ] && [ -d "${app_dir}/latest-alpine" ]
  }; then
    latest_dir_name="latest-alpine"
    obsolete_dir_name="latest"
  fi
  local latest_dir="${app_dir}/${latest_dir_name}"
  local obsolete_dir="${app_dir}/${obsolete_dir_name}"

  if [ "$(realpath -m "${src_dir}")" = "$(realpath -m "${latest_dir}")" ]; then
    # Source is already the floating directory; update it in place.
    rm -rf "${obsolete_dir}"
  else
    rm -rf "${obsolete_dir}"
    rm -rf "${latest_dir}"
    mkdir -p "${latest_dir}"
    cp -r "${src_dir}/." "${latest_dir}/"
  fi

  if [ -n "${latest_tag}" ] && [ -f "${latest_dir}/docker-compose.yml" ]; then
    replace_image_ref "${latest_dir}/docker-compose.yml" "${image}" "${latest_tag}"
  fi

  sync_versions "${app_dir}"
}

for APP_DIR in "${APP_ROOT}"/*; do
  [ -d "${APP_DIR}" ] || continue
  APP_KEY=$(basename "${APP_DIR}")

  if [ -f "${APP_DIR}/.no-auto-update" ]; then
    echo "[${APP_KEY}] .no-auto-update exists; skipping."
    continue
  fi

  cleanup_old_versions "${APP_DIR}"
  sync_versions "${APP_DIR}"

  LATEST_SEMVER_DIR=$(
    find "${APP_DIR}" -mindepth 1 -maxdepth 1 -type d -regextype posix-extended \
      -regex '.*/[0-9]+\.[0-9]+\.[0-9]+(-alpine)?$' | sort -V | tail -n 1
  )
  LATEST_ANY_DIR=$(
    find "${APP_DIR}" -mindepth 1 -maxdepth 1 -type d \
      ! -name latest ! -name latest-alpine | sort -V | tail -n 1
  )

  if [ -n "${LATEST_SEMVER_DIR}" ]; then
    TEMPLATE_DIR="${LATEST_SEMVER_DIR}"
  elif [ -n "${LATEST_ANY_DIR}" ]; then
    TEMPLATE_DIR="${LATEST_ANY_DIR}"
  elif [ -d "${APP_DIR}/latest-alpine" ]; then
    TEMPLATE_DIR="${APP_DIR}/latest-alpine"
  elif [ -d "${APP_DIR}/latest" ]; then
    TEMPLATE_DIR="${APP_DIR}/latest"
  else
    echo "[${APP_KEY}] No version directory found; skipping."
    continue
  fi

  COMPOSE_FILE="${TEMPLATE_DIR}/docker-compose.yml"
  if [ ! -f "${COMPOSE_FILE}" ]; then
    echo "[${APP_KEY}] Missing docker-compose.yml; skipping."
    continue
  fi

  FULL_IMAGE=$(
    awk -v svc="${APP_KEY}:" '
      $1 == svc { in_svc = 1; next }
      in_svc && /^  [a-zA-Z0-9_-]+:/ { exit }
      in_svc && $1 == "image:" { print $2; exit }
    ' "${COMPOSE_FILE}" | tr -d "\"'"
  )
  if [ -z "${FULL_IMAGE}" ]; then
    FULL_IMAGE=$(awk '$1 == "image:" { print $2; exit }' "${COMPOSE_FILE}" | tr -d "\"'")
  fi
  if [ -z "${FULL_IMAGE}" ]; then
    echo "[${APP_KEY}] Could not find an image reference; skipping."
    continue
  fi

  if [ ! -d "${APP_DIR}/latest" ] && [ ! -d "${APP_DIR}/latest-alpine" ]; then
    echo "[${APP_KEY}] Creating missing floating version directory from ${TEMPLATE_DIR}."
    ensure_latest "${APP_DIR}" "${TEMPLATE_DIR}" "" ""
  fi

  if [[ "${FULL_IMAGE}" == *@* ]]; then
    echo "[${APP_KEY}] Image is digest-pinned; skipping automatic tag updates."
    continue
  fi

  LAST_COMPONENT="${FULL_IMAGE##*/}"
  if [[ "${LAST_COMPONENT}" == *:* ]]; then
    IMAGE="${FULL_IMAGE%:*}"
    CURRENT_TAG="${FULL_IMAGE##*:}"
  else
    IMAGE="${FULL_IMAGE}"
    CURRENT_TAG="latest"
  fi

  if [[ "${IMAGE}" != *.*/* && "${IMAGE}" != *:*/* ]]; then
    if [[ "${IMAGE}" == */* ]]; then
      SKOPEO_IMAGE="docker.io/${IMAGE}"
    else
      SKOPEO_IMAGE="docker.io/library/${IMAGE}"
    fi
  else
    SKOPEO_IMAGE="${IMAGE}"
  fi

  echo "Checking [${APP_KEY}] -> ${SKOPEO_IMAGE} ..."
  if ! TAGS_JSON=$(skopeo list-tags "docker://${SKOPEO_IMAGE}" 2>/dev/null); then
    echo "[${APP_KEY}] Could not list registry tags; keeping current files."
    continue
  fi

  USE_ALPINE=0
  if [[ "${CURRENT_TAG}" == *-alpine || "${CURRENT_TAG}" == alpine ]]; then
    USE_ALPINE=1
  fi

  LATEST_DIR_TAG=""
  if [ "${USE_ALPINE}" -eq 1 ]; then
    if jq -e '(.Tags // []) | index("latest-alpine") != null' <<< "${TAGS_JSON}" >/dev/null; then
      LATEST_DIR_TAG="latest-alpine"
    elif jq -e '(.Tags // []) | index("latest") != null' <<< "${TAGS_JSON}" >/dev/null; then
      LATEST_DIR_TAG="latest"
    fi
    TAG_PATTERN='^v?[0-9]+\.[0-9]+\.[0-9]+-alpine$'
  else
    if jq -e '(.Tags // []) | index("latest") != null' <<< "${TAGS_JSON}" >/dev/null; then
      LATEST_DIR_TAG="latest"
    fi
    TAG_PATTERN='^v?[0-9]+\.[0-9]+\.[0-9]+$'
  fi

  if [ -n "${LATEST_DIR_TAG}" ]; then
    echo "[${APP_KEY}] Using floating tag ${LATEST_DIR_TAG}."
  fi

  RAW_TAG=$(
    jq -r '.Tags[]?' <<< "${TAGS_JSON}" \
      | grep -E "${TAG_PATTERN}" \
      | sort -V \
      | tail -n 1 || true
  )

  if [ -n "${RAW_TAG}" ]; then
    DIR_VER="${RAW_TAG#v}"
    VERSION_DIR="${APP_DIR}/${DIR_VER}"

    if [ ! -d "${VERSION_DIR}" ]; then
      echo "[${APP_KEY}] Found ${RAW_TAG}; creating ${VERSION_DIR}."
      mkdir -p "${VERSION_DIR}"
      cp -r "${TEMPLATE_DIR}/." "${VERSION_DIR}/"
      replace_image_ref "${VERSION_DIR}/docker-compose.yml" "${IMAGE}" "${RAW_TAG}"
    else
      echo "[${APP_KEY}] ${DIR_VER} is already present."
    fi

    ensure_latest "${APP_DIR}" "${VERSION_DIR}" "${IMAGE}" "${LATEST_DIR_TAG}"
  else
    echo "[${APP_KEY}] No matching version tag found."
    if [ -z "${LATEST_DIR_TAG}" ]; then
      echo "[${APP_KEY}] No matching floating tag; keeping latest pinned to the current version."
      ensure_latest "${APP_DIR}" "${TEMPLATE_DIR}" "${IMAGE}" ""
      continue
    fi

    if [ -f "${APP_DIR}/.latest-only" ]; then
      echo "[${APP_KEY}] .latest-only exists; keeping only the latest directory."
      ensure_latest "${APP_DIR}" "${TEMPLATE_DIR}" "${IMAGE}" "${LATEST_DIR_TAG}"
      continue
    fi

    if ! NEW_DIGEST=$(skopeo inspect --format '{{.Digest}}' "docker://${SKOPEO_IMAGE}:${LATEST_DIR_TAG}" 2>/dev/null); then
      echo "[${APP_KEY}] Could not inspect ${LATEST_DIR_TAG}; keeping current files."
      continue
    fi
    if [ -z "${NEW_DIGEST}" ]; then
      echo "[${APP_KEY}] Registry returned no digest for ${LATEST_DIR_TAG}; skipping."
      continue
    fi

    ensure_latest "${APP_DIR}" "${TEMPLATE_DIR}" "${IMAGE}" "${LATEST_DIR_TAG}"
    STATE_FILE="${APP_DIR}/.image-digest"
    OLD_DIGEST=""
    [ -f "${STATE_FILE}" ] && OLD_DIGEST=$(<"${STATE_FILE}")

    if [ "${NEW_DIGEST}" = "${OLD_DIGEST}" ]; then
      echo "[${APP_KEY}] ${LATEST_DIR_TAG} digest is unchanged."
      continue
    fi

    BASE_VER=$(TZ=Asia/Shanghai date +%Y%m%d)
    if [ "${USE_ALPINE}" -eq 1 ]; then
      BASE_VER="${BASE_VER}-alpine"
    fi
    DIR_VER="${BASE_VER}"
    IDX=2
    while [ -d "${APP_DIR}/${DIR_VER}" ]; do
      DIR_VER="${BASE_VER}-${IDX}"
      IDX=$((IDX + 1))
    done

    VERSION_DIR="${APP_DIR}/${DIR_VER}"
    echo "[${APP_KEY}] ${LATEST_DIR_TAG} digest changed; creating ${VERSION_DIR}."
    mkdir -p "${VERSION_DIR}"
    cp -r "${TEMPLATE_DIR}/." "${VERSION_DIR}/"
    replace_image_ref "${VERSION_DIR}/docker-compose.yml" "${IMAGE}" "@${NEW_DIGEST}"
    printf '%s\n' "${NEW_DIGEST}" > "${STATE_FILE}"
    ensure_latest "${APP_DIR}" "${VERSION_DIR}" "${IMAGE}" "${LATEST_DIR_TAG}"
  fi

  cleanup_old_versions "${APP_DIR}"
  sync_versions "${APP_DIR}"
done
