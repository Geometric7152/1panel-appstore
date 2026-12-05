# Vaultwarden (PostgreSQL)

Vaultwarden 是以 Rust 编写、兼容 Bitwarden 客户端 API 的轻量自托管服务端，支持常用密码库功能及多种客户端。它不是 Bitwarden 官方服务器，也与 Bitwarden, Inc. 无关。

当前 Alpine 镜像提供 `linux/amd64`、`linux/arm64`、`linux/arm/v6` 和 `linux/arm/v7` 架构。

此应用版本使用外部 PostgreSQL 保存数据库内容。安装时填写数据库地址、端口、库名、用户名和密码，并确保数据库可从 `1panel-network` 访问。应用的 `data` 目录也会持久化挂载，备份时请同时考虑数据库和该目录。

Web Vault 需要 HTTPS 安全上下文才能使用浏览器加密功能，建议通过反向代理配置 HTTPS。首次注册完成后，可关闭新用户注册，并定期备份数据。

项目与数据库配置说明：[Vaultwarden](https://github.com/dani-garcia/vaultwarden) · [PostgreSQL 后端](https://github.com/dani-garcia/vaultwarden/wiki/Using-the-PostgreSQL-Backend)。
