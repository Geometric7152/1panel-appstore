# 1Panel 私人应用仓库

自用的第三方 1Panel 应用商店,存放自己打包的应用。

> 非官方仓库,镜像的安全性和可用性请自行评估。

## 应用列表

| 应用 | 说明 | 默认端口 |
| --- | --- | --- |
| [EdgeEver](apps/edgeever) | AI 原生笔记应用与印象笔记 / Obsidian 替代方案。支持全平台瞬时同步、多形态富笔记（多维表格、思维导图、图表、海报）、网页剪藏与原生 MCP。Cloudflare 100% 免费托管或 Docker 自托管。 | 8787 |
| [Vaultwarden（本地 SQLite）](apps/vaultwarden) | Vaultwarden 密码管理器，使用本地 SQLite 数据库，无需单独部署数据库。 | 8081 |
| [Vaultwarden (PostgreSQL)](apps/vaultwarden-pg) | Vaultwarden 密码管理器，使用外部 PostgreSQL 数据库。 | 8080 |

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
2. 放入 `logo.png`、`data.yml`、`README.md`。
3. 新建版本文件夹(本仓库统一使用 `latest`),放入 `data.yml` 和 `docker-compose.yml`。
4. 提交后,在服务器上重新执行同步任务。

## 编写约定

- 镜像统一使用 `latest` 标签,版本文件夹也命名为 `latest`。
- Web 访问端口的变量名使用 `PANEL_APP_PORT_HTTP`,这样已安装列表里才会显示端口和跳转按钮。
- 容器接入 `1panel-network` 网络。
- 密码等敏感信息不要写进仓库,通过安装表单填写。
- 应用更新时,在 1Panel 里点「重建」重新拉取最新镜像。
