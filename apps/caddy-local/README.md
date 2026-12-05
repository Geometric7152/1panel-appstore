## 产品介绍

**Caddy** 使用自建 Caddy 镜像集成 Cloudflare DNS 插件，提供基于 DNS-01 验证的自动 HTTPS 服务。

镜像地址：`ghcr.io/liangyuan33/caddy:latest`

## 主要功能

- 支持通过 Cloudflare DNS-01 自动申请和续期 HTTPS 证书。
- 支持静态文件浏览。
- 支持 amd64 和 arm64 平台。

## 配置和使用说明

HTTP 和 HTTPS 端口固定映射为宿主机 `80:80` 和 `443:443`，并映射 UDP `443` 以支持 HTTP/3。安装前请确保宿主机 `80` 和 `443` 端口未被占用。

安装时可填写 **Cloudflare API 令牌**：启用 Cloudflare DNS-01 自动 HTTPS 时填写，需要具有对应域名的 Zone:DNS:Edit 权限。

模板默认通过 HTTP `80` 端口提供静态文件服务。域名和站点规则不作为安装变量设置，请编辑应用目录中的 `Caddyfile` 进行配置。例如：

```text
{
    acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}
}

dav.example.com {
    root * /srv
    encode zstd gzip
    file_server browse
}
```

将 `dav.example.com` 替换为已解析到服务器的域名。配置后 Caddy 会自动申请 HTTPS 证书，并将 HTTP 请求重定向到 HTTPS；默认 HTTPS 端口为 `443`。

文件保存在应用目录下的 `data/srv`，可直接通过 1Panel 文件管理查看或替换。
