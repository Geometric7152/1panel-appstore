## 产品介绍

**Caddy** 使用自建 Caddy 镜像集成 Cloudflare DNS 插件，提供基于 DNS-01 验证的自动 HTTPS 服务。

镜像地址：`ghcr.io/liangyuan33/caddy:latest`

## 主要功能

- 支持通过 Cloudflare DNS-01 自动申请和续期 HTTPS 证书。
- 支持静态文件浏览。
- 支持 amd64 和 arm64 平台。

## 配置和使用说明

安装时需要填写：

- **HTTP 端口**：对外 HTTP 端口，默认 `8080`。
- **HTTPS 端口**：对外 HTTPS 端口，默认 `8443`。
- **域名**：已解析到服务器的域名，例如 `dav.example.com`。
- **Cloudflare API 令牌**：需要具有该域名 Zone:DNS:Edit 权限。

安装完成后，通过以下地址访问：

```text
https://域名:8443
```

文件保存在应用目录下的 `data/srv`，可直接通过 1Panel 文件管理查看或替换。

> 如果通过公网访问，请使用 Nginx、1Panel 反向代理或防火墙启用 HTTPS，并限制访问来源。不要使用弱密码。
