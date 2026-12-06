# 1Panel 私人应用仓库

自用的第三方 1Panel 应用商店，存放个人维护的应用，包括集成 Cloudflare DNS 插件的 Caddy。

> 非官方仓库,镜像的安全性和可用性请自行评估。

## 应用列表

| 应用 | 说明 | 默认端口 |
| --- | --- | --- |
| [EdgeEver](apps/edgeever-custom) | 自托管笔记与知识管理工作区，支持多端同步、网页剪藏及 AI/MCP 协作。 | 8787 |
| [Blinko](apps/blinko-custom) | 开源自托管的个人轻量笔记工具，数据库地址可手动配置。 | 1111 |
| [Vaultwarden](apps/vaultwarden-custom) | 自托管的密码管理服务，兼容 Bitwarden 客户端，可设置是否允许新用户注册。 | 40031 |
| [cloudflared](apps/cloudflared-custom) | Cloudflare Tunnel 客户端，通过令牌连接 Cloudflare Tunnel。 | 无（出站隧道） |
| [Syncthing](apps/syncthing-custom) | 开源点对点文件同步工具，可在授权设备间同步指定文件夹，支持局域网自动发现、加密传输、跨网络中继及可选文件版本管理，无需中心云盘。 | 8384 |
| [Vaultwarden-pg](apps/vaultwarden-pg-custom) | 兼容 Bitwarden 客户端的轻量自托管密码服务，需连接外部 PostgreSQL。 | 8080 |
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

### 从官方或第三方商店导入单个应用

在 GitHub 仓库页面按以下步骤操作:

1. 打开 **Actions** 标签页,在左侧选择 **手动导入单个应用**。
2. 点击 **Run workflow**,选择要运行的目标分支并填写参数:
   - **app_key**: 源商店 `apps/` 下的原始应用目录名,每次填写一个,不要手动添加 `-custom`。例如源目录是 `apps/bitwarden`,这里填写 `bitwarden`。
   - **repository**: 商店仓库的公开 HTTPS 地址,默认是 `https://github.com/1Panel-dev/appstore.git`;也可以填写第三方商店地址。
   - **ref**: 可选的分支或标签;留空时使用该仓库的默认分支。
3. 点击绿色的 **Run workflow** 按钮开始导入。

流程只拉取所选的一个应用,不会定时运行。导入到本仓库时会自动在应用目录名和应用 key 后添加 `-custom`;官方商店的 `bitwarden` 会映射为 `apps/vaultwarden-custom`,其他应用按原始目录名添加后缀。导入结果会提交到当前仓库。之后现有的自动更新流程会继续检查该应用的 Docker 镜像版本。此流程不会持续同步上游商店对应用配置的后续修改。服务器端再按上面的计划任务拉取本仓库,并在 1Panel 中同步本地应用。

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
