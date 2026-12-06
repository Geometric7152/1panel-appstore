# Vaultwarden：远程 PostgreSQL 与 S3 附件

此应用使用 `liangyuan3/vaultwarden-pg-s3:1.37.5`，通过外部 PostgreSQL 保存数据库，并将附件存储到 S3。Compose 不会创建 PostgreSQL 服务端容器；数据库和 S3 服务必须能从 1Panel 的 `1panel-network` 访问。

## 配置

- **公开访问域名**：填写用户访问服务的完整 URL，例如 `https://vault.example.com`。建议通过反向代理启用 HTTPS。
- **`DATABASE_URL`**：填写不带查询参数的 PostgreSQL URI，例如：

  ```text
  postgresql://vaultwarden:URL_ENCODED_PASSWORD@db.example.com:5432/vaultwarden
  ```

  这是数据库连接 URI，不要把 PostgreSQL 凭证填入其他字段。用户名或密码包含 `@`、`:`、`/`、`?`、`#`、`%` 等 URI 特殊字符时，须按 URI 组件进行百分号编码（例如 `@` 编码为 `%40`）。URI 中不要附加查询参数；安装表单会根据加密选项追加 TLS 参数。
- **PostgreSQL 连接加密**：安装时选择不加密（`disable`）、要求加密（`require`）、加密并验证 CA（`verify-ca`），或同时验证 CA 和服务器主机名（`verify-full`）。默认是 `require`，即要求 TLS 加密，但不验证服务器身份。选择 `verify-ca` 或 `verify-full` 时，将 CA 证书放入应用的 `data` 目录，并填写容器内路径，例如 `/data/postgres-ca.pem`。`verify-full` 还要求连接主机名与证书匹配。
- **`ATTACHMENTS_FOLDER`**：填入 S3 URI，例如 `s3://my-bucket/vaultwarden/attachments?default_storage_class=STANDARD`。S3 兼容服务的 endpoint 可作为 URI 查询参数传入，endpoint 值必须 URL 编码。
- **AWS 凭证**：填写对象存储提供的 `AWS_REGION`、`AWS_ACCESS_KEY_ID` 和 `AWS_SECRET_ACCESS_KEY`。需要临时凭证时填写可选的 `AWS_SESSION_TOKEN`。
- **注册**：`SIGNUPS_ALLOWED` 默认关闭。确认需要开放注册后再显式启用。

## S3 endpoint 与兼容服务

AWS S3 通常不需要在 `ATTACHMENTS_FOLDER` 中指定 endpoint。R2 或其他 S3 兼容服务可将 endpoint 与区域写入 URI 查询参数。Cloudflare R2 示例：

```text
s3://my-bucket/vaultwarden/attachments?endpoint=https%3A%2F%2FACCOUNT_ID.r2.cloudflarestorage.com&region=auto&default_storage_class=STANDARD
```

将 `ACCOUNT_ID` 替换为实际账户 ID；`AWS_REGION` 和 URI 中的 `region` 应按服务商要求填写（R2 通常使用 `auto`）。其他兼容服务同样将完整 endpoint URL 进行百分号编码，例如 `https://s3.example.com` 编码为 `https%3A%2F%2Fs3.example.com`。查询参数之间使用未编码的 `&` 分隔。R2 等不支持其他存储类别的服务应显式设置 `default_storage_class=STANDARD`。

配置了 S3 但 endpoint、权限或存储桶不可用时，附件读写会失败；应用不会自动回退到本地附件目录。

## 附件迁移与备份

从本地附件存储迁移时，先停止写入并备份 PostgreSQL 和应用 `data` 目录，再将现有附件按原有相对目录结构复制到 URI 指定的存储桶/prefix。保持数据库中的附件记录与对象 key 对应，核对对象数量和读取正常后，再启用 S3 配置并恢复服务。不要删除原附件，直到迁移验证完成。

`./data:/data` 挂载用于持久化 RSA 密钥、`config.json` 及临时文件；它不是 S3 附件目录。定期分别备份 PostgreSQL 数据库、整个应用 `data` 目录及 S3 附件对象。恢复时需要使用匹配的数据库、密钥文件和附件对象。
