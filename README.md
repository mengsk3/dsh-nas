# DSH Docker 镜像

一个用于在 Docker 中运行 **DeepSeek Harness（DSH）Web UI** 的非官方镜像构建仓库。

DeepSeek Harness 是一个基于插件架构的 AI Agent 运行框架。DSH 官方目前只提供 npm 包 `@deepseek-ai/dsh`，没有官方 Docker 镜像。本仓库用官方 npm 包自建镜像，并提供 GitHub Actions 工作流，在 DSH 发布新版本时自动重新构建并推送到 Docker Hub。

## 这个库能做什么

- **在容器里运行 DSH Web UI**：把 Node.js 版 DSH 打包成 Linux 镜像，用浏览器访问其界面。
- **处理容器网络访问**：DSH 的 `--host` 不接受 `0.0.0.0`，启动脚本会自动选择容器自己的 IPv4；同时通过 `--public-url` 和 `--trusted-host` 支持从局域网用 NAS 的 IP 访问。
- **数据持久化**：配置、会话、凭据和插件保存在挂载的 `/data` 目录；代码工作区挂载到 `/workspace`。
- **自动跟随 DSH 更新**：GitHub Actions 每 6 小时查询 npm 上 `@deepseek-ai/dsh` 的 `latest` 版本；发现新版本时自动构建 `linux/amd64` 和 `linux/arm64` 镜像并推送到 Docker Hub（版本号标签和 `:latest`），已发布过的版本自动跳过。
- **自动拉取更新**：附带 `auto-update.sh`，可定时在 NAS/服务器上拉取最新镜像，只在镜像变化时备份数据并重建容器。

> 本仓库不是 DeepSeek 官方仓库。DSH 处于开发者预览阶段，版本迭代较快，升级前请自行备份数据。

## 目录结构

```text
.
├── Dockerfile                    # 基于官方 npm 包构建 DSH 镜像
├── entrypoint.sh                 # 容器启动脚本：绑定容器 IP、生成访问地址
├── docker-compose.yml            # Compose 部署配置
├── .env.example                  # 环境变量模板
├── auto-update.sh                # 定时拉取新镜像并在变化时重建容器
├── .github/workflows/publish.yml # GitHub Actions：自动构建多架构镜像并推送
└── *.md                          # 使用与排错说明（见下方文档列表）
```

## 镜像内容

- 基础镜像：`node:26.14.0-bookworm-slim`
- DSH：npm 包 `@deepseek-ai/dsh`，默认版本见 `Dockerfile` 的 `DSH_VERSION`
- 额外工具：`git`、`ripgrep`、`bubblewrap`、`procps`、`pnpm`（供 DSH 插件管理使用）
- 环境变量：`DSH_HOME=/data`
- 容器工作目录：`/workspace`
- 默认暴露端口：`3080`

本地构建示例：

```bash
docker build -t dsh-nas:latest --build-arg DSH_VERSION=latest .
```

## 运行方式

复制环境变量模板并填写自己的参数：

```bash
cp .env.example .env
```

关键配置：

```dotenv
# 浏览器访问 NAS 时使用的局域网 IP（示例地址，请改成自己的）
DSH_LAN_HOST=192.168.1.100
# NAS 上对外发布的端口
DSH_PORT=3080
# 镜像来源：本机构建用本地标签，或填镜像仓库地址以拉取
DSH_IMAGE=docker.io/<dockerhub-用户名>/dsh-nas:latest
# 可选：DeepSeek API Key；留空也可以在网页「设置 → 模型」里填写
DEEPSEEK_API_KEY=
```

启动：

```bash
docker compose pull dsh
docker compose up -d --no-build
docker compose logs --tail=100 dsh
```

日志中的 `dsh web:` 后面是带一次性 token 的登录链接，首次登录后浏览器会获得签名 Cookie。

## 自动构建与自动更新

- **云端构建**：仓库内的 [publish.yml](.github/workflows/publish.yml) 每 6 小时检查一次 npm 上 DSH 的 `latest` 版本，使用 GitHub Actions 构建 `linux/amd64`、`linux/arm64` 多架构镜像并推送到 Docker Hub。需要在 GitHub 仓库的 Actions Secrets 中配置 `DOCKERHUB_USERNAME` 和 `DOCKERHUB_TOKEN`，并在 Docker Hub 准备好对应的公共仓库。
- **服务器更新**：[auto-update.sh](auto-update.sh) 读取 `docker-compose.yml` 与 `.env`，拉取 `DSH_IMAGE` 指向的镜像；只有镜像 ID 发生变化时才停止容器、把 `data/` 备份到 `backups/` 并重建容器，否则不重启。可用 cron 或 NAS 计划任务每 6 小时执行一次。

## 安全说明

- DSH Web UI 背后是一个能在容器内执行命令、修改挂载文件的 Agent。登录链接中的 token 是访问凭据，请勿公开分享。
- 建议只把 NAS 上的专用工作区目录挂载进容器，不要挂载整个数据卷、照片库或 Docker socket。
- 不要在路由器上把 DSH 端口直接映射到公网。需要远程访问时，优先使用 VPN，或自行配置带 HTTPS 与认证的反向代理。
- `data/`、`backups/` 和真实 `.env` 可能包含 API Key、会话内容与凭据，不要提交到 git，也不要分享给他人。
- `.env.example` 只是占位模板，不包含任何真实密钥。

## 文档

- [README.md](README.md)：本文件，项目概览
- [DockerHub自动构建与NAS自动更新.md](DockerHub自动构建与NAS自动更新.md)：Docker Hub 推送、NAS 拉取与自动更新的完整步骤
- [GitHub网页版操作指南.md](GitHub网页版操作指南.md)：只用浏览器的 GitHub 网页操作步骤
- [上传镜像到仓库.md](上传镜像到仓库.md)：手动把镜像推送到其他仓库的方法
- [GitHub自动构建与NAS自动更新.md](GitHub自动构建与NAS自动更新.md)：GHCR 方案的原理说明（历史备查）

## 免责声明

本仓库为社区自建配方，与 DeepSeek 官方无关。DSH 的开发节奏与版本兼容性由其官方决定，自动构建或自动升级可能因上游变化而失败；请自行评估并在升级前备份数据。
