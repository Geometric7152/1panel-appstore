## 产品介绍

**Vaultwarden-PG** 是连接远程 PostgreSQL 存储数据的 Vaultwarden 自托管密码服务，兼容 Bitwarden 客户端。本应用不会安装或启动 PostgreSQL 容器。

安装前请准备一个可从 Vaultwarden 容器访问的远程 PostgreSQL 数据库，并创建数据库及对应用户。安装时填写远程 PostgreSQL 主机、端口、数据库名、用户名和密码。

PostgreSQL 连接默认启用加密（`require`）；如果远程数据库未配置 TLS，可在安装选项中手动切换为不加密。

Vaultwarden 的附件及其他文件仍保存在应用目录的 `data` 文件夹中；PostgreSQL 只用于存储数据库数据。部署后，在 Bitwarden 客户端中配置此服务的访问地址。

## 注册设置

安装时可选择是否允许新用户注册。注册用户后建议关闭注册功能。

## 数据备份

请同时备份 PostgreSQL 数据库和应用目录中的 `data` 文件夹。
