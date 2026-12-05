## 产品介绍

**Caddy WebDAV** 使用自建 Caddy 镜像集成 [caddy-webdav](https://github.com/mholt/caddy-webdav) 插件，提供轻量化的 WebDAV 文件存储与浏览服务。

镜像地址：`ghcr.io/liangyuan33/caddy-webdav:latest`

## 主要功能

- 支持 WebDAV 协议上传、下载、创建目录及删除文件。
- 支持通过用户名和 Bcrypt 密码哈希进行 HTTP Basic Auth 鉴权。
- 支持通过 Cloudflare DNS-01 自动申请和续期 HTTPS 证书。
- 支持静态文件浏览。
- 支持 amd64 和 arm64 平台。

## 配置和使用说明

安装时需要填写：

- **WebDAV 端口**：对外访问端口，默认 `8080`。
- **用户名**：WebDAV 登录用户名。
- **Bcrypt 密码哈希**：可在任意已运行 Caddy 或 Docker 环境中生成：

- **域名**：已解析到服务器的域名，例如 `dav.example.com`。
- **Cloudflare API 令牌**：需要具有该域名 Zone:DNS:Edit 权限。

```bash
docker run --rm ghcr.io/liangyuan33/caddy-webdav:latest caddy hash-password --plaintext '您的密码'
```

安装完成后，通过以下地址访问：

```text
http://服务器地址:端口/dav
```

文件保存在应用目录下的 `data/srv`，可直接通过 1Panel 文件管理查看或替换。

> 如果通过公网访问，请使用 Nginx、1Panel 反向代理或防火墙启用 HTTPS，并限制访问来源。不要使用弱密码。
