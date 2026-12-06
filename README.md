# 1Panel 私人应用仓库

自用的第三方 1Panel 应用商店，存放个人维护的应用，包括集成 Cloudflare DNS 插件的 Caddy。

> 非官方仓库,镜像的安全性和可用性请自行评估。

## 应用列表

| 应用 | 说明 | 默认端口 |
| --- | --- | --- |
| [EdgeEver](apps/edgeever-custom) | 自托管笔记与知识管理工作区，支持多端同步、网页剪藏及 AI/MCP 协作。 | 8787 |
| [Blinko](apps/blinko-custom) | 开源自托管的个人轻量笔记工具，数据库地址可手动配置。 | 1111 |
| [Memos](apps/memos-custom) | 隐私优先的轻量级自托管笔记服务，支持 Markdown 和笔记分享。 | 5230 |
| [Vaultwarden](apps/vaultwarden-custom) | 自托管的密码管理服务，兼容 Bitwarden 客户端，可设置是否允许新用户注册。 | 40031 |
| [AdGuard Home](apps/adguardhome-custom) | 网络级广告、跟踪器和恶意网站拦截 DNS 服务，支持家庭网络保护与自定义规则。 | 23001（初始设置）/ 23000（Web）/ 20053（DNS） |
| [cloudflared](apps/cloudflared-custom) | Cloudflare Tunnel 客户端，通过令牌连接 Cloudflare Tunnel。 | 无（出站隧道） |
| [Syncthing](apps/syncthing-custom) | 开源点对点文件同步工具，可在授权设备间同步指定文件夹，支持局域网自动发现、加密传输、跨网络中继及可选文件版本管理，无需中心云盘。 | 8384 |
| [Vaultwarden-pg](apps/vaultwarden-pg-custom) | 兼容 Bitwarden 客户端的轻量自托管密码服务，需连接外部 PostgreSQL。 | 8080 |
| [Vaultwarden-pg-s3](apps/vaultwarden-pg-s3-custom) | 兼容 Bitwarden 客户端的轻量自托管密码服务，使用外部 PostgreSQL 和 S3 存储附件。 | 8080 |
| [Caddy](apps/caddy-custom) | 基于自建 Caddy 镜像，集成 Cloudflare DNS 插件，支持 DNS-01 自动 HTTPS 证书。 | 443 |

## 目录结构

```
apps/
└── <应用key>/
    ├── logo.png          # 应用图标,建议 180×180
    ├── data.yml          # 应用声明
    ├── README.md         # 应用说明
    └── <版本号>/
        ├── data.yml          # 安装表单参数
        └── docker-compose.yml
```

## 使用方法

在服务器的 1Panel 里新建一个 **计划任务**(类型选 Shell 脚本),内容如下:

```bash
#!/bin/bash
set -e
cd /opt
if [ -d 1panel-apps ]; then
  git -C 1panel-apps pull
else
  git clone [https://github.com/liangyuan33/1panel-appstore.git](https://github.com/liangyuan33/1panel-appstore.git) 1panel-apps
fi
mkdir -p /opt/1panel/resource/apps/local
cp -r /opt/1panel-apps/apps/* /opt/1panel/resource/apps/local/
```

执行后,到 **应用商店** 点击 **同步本地应用**,即可搜索并安装。

## 新增应用

1. 在 `apps/` 下新建以应用 key 命名的文件夹。
2. 应用目录名和 `additionalProperties.key` 使用相同名称,并以 `-custom` 结尾。
3. 放入 `logo.png`、`data.yml`、`README.md`。
4. 新建版本文件夹(名称与镜像标签一致,如 `latest` 或具体版本号),放入 `data.yml` 和 `docker-compose.yml`。
5. 提交后,在服务器上重新执行同步任务。

## 编写约定

- 镜像标签与版本文件夹名保持一致。
- Web 访问端口的变量名使用 `PANEL_APP_PORT_HTTP`,这样已安装列表里才会显示端口和跳转按钮。
- 容器接入 `1panel-network` 网络。
- 密码等敏感信息不要写进仓库,通过安装表单填写。
- 应用更新时,在 1Panel 里点「重建」重新拉取最新镜像。
