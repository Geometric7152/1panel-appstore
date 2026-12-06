# rclone-backup

使用官方 `rclone/rclone:1.76.0` 基础镜像，将宿主机 `/opt/1panel/apps` 以只读方式挂载到容器 `/source`，并按 cron 表达式定时运行 `rclone copy`。该应用不使用 `sync`，因此不会因为源端文件被删除而删除远端文件。

## 配置与启动

1. 在 `data/config/rclone.conf` 中配置远程。首次启动时如果文件不存在，容器会在日志中提示并等待；放入配置后会自动继续。文件内容包含访问密钥，应用会将权限设为 `600`，请勿将该文件上传到公开仓库。
2. 在应用表单中填写备份远程和路径，例如 `mega:1panel-apps-backup`，以及 cron 表达式。表达式使用标准五段格式：`分 时 日 月 周`，默认 `0 3 * * *`（每天 03:00，使用所选时区）。
3. 备份源目录默认是宿主机 `/opt/1panel/apps`，容器内只读挂载为 `/source`。日志写入应用数据目录 `data/logs/backup.log`。
4. 网络默认使用外部 Docker 网络 `1panel-network`。如需使用其他已创建的外部网络，请将表单中的网络名改成该网络名。

容器每 30 秒检查一次计划；一次备份失败只会记录错误，不会退出容器。cron 表达式支持分钟、小时、日、月、星期的数字、范围、列表和步长。

## rclone 配置示例

可以直接配置 MEGA、Filen、B2、S3、WebDAV 等 rclone 支持的远程，也可以在存储远程上再套一层 `crypt`。下面示例中的密钥仅为占位内容：

```ini
[cloud]
type = mega
user = your-account@example.com
pass = OBFUSCATED_MEGA_PASSWORD

[backup-crypt]
type = crypt
remote = cloud:1panel-apps-backup
password = OBFUSCATED_CRYPT_PASSWORD
password2 = OBFUSCATED_CRYPT_SALT
```

使用 crypt 时，务必将 crypt 密码和 salt 另存到安全的独立位置。丢失它们将无法解密备份。rclone 配置里的密码遮蔽不等同于加密，仍须保护整个 `rclone.conf` 文件。

## 排除规则、传输和保留期限

- 默认排除 `**/logs/**`、`**/tmp/**`、`**/cache/**`、`**/icon_cache/**` 和 `**/*.sock`。表单中使用逗号分隔规则。
- `--transfers` 默认 `2`；`--bwlimit` 默认 `off`（不限速），也可填 rclone 接受的限速值，例如 `10M`。
- “最大源文件年龄（天）”默认 `0`（关闭）。设为正整数后，任务会增加 `--max-age Nd`；这只限制本次被选中上传的源文件年龄，不会清理远端已有文件，也不是远端备份保留策略。
- 如果需要保存被覆盖文件的历史版本，可将 `--backup-dir` 指向同一远程下按日期区分的目录。它只保留被覆盖的版本，不会生成完整的每日快照；清理历史目录需另行制定并验证远端清理策略。请勿直接对主备份路径执行删除操作。

## SQLite 数据库（可选）

运行中的 SQLite 文件直接复制可能得到不一致的数据。表单中的“SQLite 在线备份”默认关闭；启用后，容器会在每次复制前查找源目录下的 `*.sqlite3` 文件，并用 `sqlite3 .backup` 生成一致性副本，再把副本上传到远端相同相对路径。启用该选项时，源文件本身会从普通复制中排除；如果备份失败，本轮任务会记录失败并跳过上传，避免退回到复制原始数据库文件。

此选项会增加临时磁盘空间和 CPU 开销。当前仅自动处理 `.sqlite3` 后缀；其他命名或数据库格式应单独安排备份。Dockerfile 从固定版本的官方 rclone 镜像构建，并仅额外安装 SQLite CLI 和时区数据。

## 资源与镜像

内存和 CPU 限制分别由表单的 `${MEMORY_LIMIT}`、`${CPUS}` 设置。镜像基于固定版本 `rclone/rclone:1.76.0`，使用 shell 循环调度，不依赖 cron 守护进程。

## Logo

请自行准备并放置应用图标：`apps/rclone-backup/logo.png`。
