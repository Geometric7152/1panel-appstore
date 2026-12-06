#!/bin/sh

umask 077
mkdir -p /logs
LOG_FILE=/logs/backup.log
RCLONE_CONFIG=${RCLONE_CONFIG:-/config/rclone/rclone.conf}
CONFIG_MISSING_NOTIFIED=0
INVALID_CRON_NOTIFIED=0
LAST_RUN_KEY=

log() {
    printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S%z')" "$*" >> "$LOG_FILE"
}

cron_matches() {
    current_time=$(date '+%M %H %d %m %w')
    awk -v schedule="$CRON_SCHEDULE" -v current_time="$current_time" '
        function field_matches(expression, value, minimum, maximum, part_count, parts, i, part, slash_count, slash_parts, step, range_count, range_parts, start, end, matched) {
            if (expression == "") {
                invalid = 1
                return 0
            }
            part_count = split(expression, parts, ",")
            matched = 0
            for (i = 1; i <= part_count; i++) {
                part = parts[i]
                slash_count = split(part, slash_parts, "/")
                if (slash_count > 2 || part == "") {
                    invalid = 1
                    return 0
                }
                step = 1
                if (slash_count == 2) {
                    if (slash_parts[2] !~ /^[0-9]+$/ || slash_parts[2] < 1) {
                        invalid = 1
                        return 0
                    }
                    step = slash_parts[2]
                }
                range_count = split(slash_parts[1], range_parts, "-")
                if (range_count > 2) {
                    invalid = 1
                    return 0
                }
                if (slash_parts[1] == "*") {
                    start = minimum
                    end = maximum
                } else if (range_count == 2) {
                    if (range_parts[1] !~ /^[0-9]+$/ || range_parts[2] !~ /^[0-9]+$/) {
                        invalid = 1
                        return 0
                    }
                    start = range_parts[1]
                    end = range_parts[2]
                } else {
                    if (range_parts[1] !~ /^[0-9]+$/) {
                        invalid = 1
                        return 0
                    }
                    start = range_parts[1]
                    end = slash_count == 2 ? maximum : start
                }
                if (start < minimum || end > maximum || start > end) {
                    invalid = 1
                    return 0
                }
                if (value >= start && value <= end && (value - start) % step == 0) {
                    matched = 1
                }
            }
            return matched
        }
        BEGIN {
            gsub(/^[ \t]+|[ \t]+$/, "", schedule)
            field_count = split(schedule, fields, /[ \t]+/)
            time_count = split(current_time, values, " ")
            if (field_count != 5 || time_count != 5) {
                exit 2
            }

            minute_match = field_matches(fields[1], values[1], 0, 59)
            hour_match = field_matches(fields[2], values[2], 0, 23)
            day_match = field_matches(fields[3], values[3], 1, 31)
            month_match = field_matches(fields[4], values[4], 1, 12)
            weekday_match = field_matches(fields[5], values[5], 0, 6)
            if (invalid) {
                exit 2
            }

            day_wildcard = fields[3] == "*"
            weekday_wildcard = fields[5] == "*"
            if (day_wildcard && weekday_wildcard) {
                calendar_match = 1
            } else if (day_wildcard) {
                calendar_match = weekday_match
            } else if (weekday_wildcard) {
                calendar_match = day_match
            } else {
                calendar_match = day_match || weekday_match
            }

            if (minute_match && hour_match && month_match && calendar_match) {
                exit 0
            }
            exit 1
        }
    '
}

copy_source() {
    set -f
    previous_ifs=$IFS
    IFS=,
    set -- --config "$RCLONE_CONFIG" --transfers "$TRANSFERS" --bwlimit "$BWLIMIT" --log-level INFO
    for pattern in $EXCLUDE_PATTERNS; do
        [ -n "$pattern" ] && set -- "$@" --exclude "$pattern"
    done
    IFS=$previous_ifs
    if [ "$MAX_AGE_DAYS" -gt 0 ]; then
        set -- "$@" --max-age "${MAX_AGE_DAYS}d"
    fi
    if [ "$SQLITE_BACKUP_ENABLED" = "true" ]; then
        set -- "$@" --exclude "**/*.sqlite3" --exclude "*.sqlite3"
    fi

    rclone copy /source "$BACKUP_REMOTE" "$@" >> "$LOG_FILE" 2>&1
}

backup_sqlite_databases() {
    stage_dir=$(mktemp -d /tmp/rclone-sqlite-backup.XXXXXX) || {
        log "ERROR: Could not create temporary SQLite backup directory."
        return 1
    }
    failure_marker="${stage_dir}.failed"
    count_file="${stage_dir}.count"
    printf '0\n' > "$count_file"

    if [ "$MAX_AGE_DAYS" -gt 0 ]; then
        find /source -type f -name '*.sqlite3' -mtime "-${MAX_AGE_DAYS}" -print 2>> "$LOG_FILE"
    else
        find /source -type f -name '*.sqlite3' -print 2>> "$LOG_FILE"
    fi |
        while IFS= read -r database; do
            relative_path=${database#/source/}
            output_file="$stage_dir/$relative_path"
            mkdir -p "$(dirname "$output_file")" || {
                log "ERROR: Could not create staging directory for $relative_path."
                printf '1\n' > "$failure_marker"
                continue
            }
            if sqlite3 "$database" ".backup '$output_file'" >> "$LOG_FILE" 2>&1; then
                count=$(cat "$count_file")
                printf '%s\n' "$((count + 1))" > "$count_file"
            else
                log "ERROR: SQLite online backup failed for $relative_path."
                printf '1\n' > "$failure_marker"
            fi
        done

    if [ -f "$failure_marker" ]; then
        rm -rf "$stage_dir"
        rm -f "$failure_marker" "$count_file"
        return 1
    fi

    count=$(cat "$count_file")
    if [ "$count" -eq 0 ]; then
        log "SQLite online backup enabled, but no *.sqlite3 files were found."
        rm -rf "$stage_dir"
        rm -f "$failure_marker" "$count_file"
        return 0
    fi

    set -f
    previous_ifs=$IFS
    IFS=,
    set -- --config "$RCLONE_CONFIG" --transfers "$TRANSFERS" --bwlimit "$BWLIMIT" --log-level INFO
    for pattern in $EXCLUDE_PATTERNS; do
        [ -n "$pattern" ] && set -- "$@" --exclude "$pattern"
    done
    IFS=$previous_ifs
    if [ "$MAX_AGE_DAYS" -gt 0 ]; then
        set -- "$@" --max-age "${MAX_AGE_DAYS}d"
    fi
    rclone copy "$stage_dir" "$BACKUP_REMOTE" "$@" >> "$LOG_FILE" 2>&1
    result=$?
    rm -rf "$stage_dir"
    rm -f "$failure_marker" "$count_file"
    return "$result"
}

run_backup() {
    case "$TRANSFERS" in
        ''|*[!0-9]*|0)
            log "ERROR: TRANSFERS must be a positive integer; skipping this backup."
            return 1
            ;;
    esac
    case "$MAX_AGE_DAYS" in
        ''|*[!0-9]*)
            log "ERROR: MAX_AGE_DAYS must be a non-negative integer; skipping this backup."
            return 1
            ;;
    esac
    case "$SQLITE_BACKUP_ENABLED" in
        true|false) ;;
        *)
            log "ERROR: SQLITE_BACKUP_ENABLED must be true or false; skipping this backup."
            return 1
            ;;
    esac

    log "Starting backup to $BACKUP_REMOTE."
    if [ "$SQLITE_BACKUP_ENABLED" = "true" ]; then
        if ! backup_sqlite_databases; then
            log "ERROR: SQLite backup stage failed; skipping source upload."
            return 1
        fi
    fi

    if copy_source; then
        log "Backup completed successfully."
        return 0
    fi

    log "ERROR: rclone copy failed."
    return 1
}

log "rclone-backup scheduler started; schedule: $CRON_SCHEDULE"
while :; do
    if [ ! -f "$RCLONE_CONFIG" ]; then
        if [ "$CONFIG_MISSING_NOTIFIED" -eq 0 ]; then
            log "rclone.conf not found at $RCLONE_CONFIG; waiting for the configuration file."
            CONFIG_MISSING_NOTIFIED=1
        fi
    else
        CONFIG_MISSING_NOTIFIED=0
        if ! chmod 600 "$RCLONE_CONFIG"; then
            log "ERROR: Could not set rclone.conf permissions to 600; waiting before retry."
        elif [ ! -d /source ]; then
            log "ERROR: Backup source mount /source is unavailable."
        else
            current_key=$(date '+%Y%m%d%H%M')
            if cron_matches; then
                INVALID_CRON_NOTIFIED=0
                if [ "$LAST_RUN_KEY" != "$current_key" ]; then
                    LAST_RUN_KEY=$current_key
                    run_backup || log "Backup attempt failed; scheduler will continue."
                fi
            else
                cron_status=$?
                if [ "$cron_status" -eq 2 ] && [ "$INVALID_CRON_NOTIFIED" -eq 0 ]; then
                    log "ERROR: Invalid cron expression '$CRON_SCHEDULE'; expected five valid fields."
                    INVALID_CRON_NOTIFIED=1
                elif [ "$cron_status" -eq 1 ]; then
                    INVALID_CRON_NOTIFIED=0
                fi
            fi
        fi
    fi
    sleep 30
done
