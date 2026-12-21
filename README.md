# DSH Docker 镜像（适用于 NAS 的 Docker 部署）/ DSH Docker Image (for NAS Docker Deployments)

**简体中文** | [English](#english)

# 简体中文

将 **DeepSeek Harness（DSH）Web UI** 运行在 Docker 中的非官方多架构镜像构建仓库。

基于官方 npm 包 [`@deepseek-ai/dsh`](https://www.npmjs.com/package/@deepseek-ai/dsh) 构建。**适用于 NAS 的 Docker 部署，本人已亲测适配绿联 NAS（UGOS Docker）**，也适用于其他支持 Docker 的 Linux 主机与 NAS。

> 本项目由社区维护，不是 DeepSeek 或绿联（UGREEN）官方项目。DSH 处于开发者预览阶段，版本迭代较快，升级前请自行备份数据。

## 特性

- **适合 NAS Docker 环境**：DSH 不支持绑定 `0.0.0.0`，入口脚本会自动识别容器自己的网卡地址，配合 NAS 的“宿主机端口 → 容器端口 `3080`”映射即可访问。
- **多架构**：提供 `linux/amd64` 与 `linux/arm64` 镜像，支持主流 x86 与 ARM NAS。
- **环境变量配置访问地址**：通过 `DSH_PUBLIC_URL`、`DSH_TRUSTED_HOST`、`DSH_TRUSTED_EXTRA` 适配局域网 IP、固定域名或反向代理访问。
- **数据持久化**：`/data` 保存配置、会话、凭据和插件；`/workspace` 映射给 Agent 使用的专用项目目录。
- **自动构建发布**：GitHub Actions 定时检查 npm 上 DSH 的 `latest` 新版本，自动构建多架构镜像并推送到 Docker Hub。
- **自动拉取更新**：附带 `auto-update.sh`，在 NAS 上定时拉取 `:latest`，只在镜像变化时备份数据并重建容器。
- **可选远程访问反代配置**：提供 `Caddyfile` 与 `docker-compose.remote.yml`，用于远程中转域名会变化时固定 Host/Origin。

## 实机验证

- 已在绿联 NAS 的 UGOS Docker 环境中完成实际部署与运行测试，可正常启动、访问 Web UI 并进行对话。
- GitHub Actions 自动构建、推送到 Docker Hub、生成 `amd64` + `arm64` 多架构镜像的流程已验证跑通。

> 不同 NAS 品牌、型号与系统版本的 Docker 界面和版本可能存在差异；本项目不保证所有设备开箱即用，请以实际日志为准。

## 目录结构

```text
.
├── Dockerfile                       # 基于官方 npm 包构建 DSH 镜像
├── entrypoint.sh                    # 容器启动脚本：识别容器 IP、处理公开地址与受信任主机
├── docker-compose.yml               # 默认 Compose 配置（单容器，直接发布 DSH 端口）
├── docker-compose.remote.yml        # 可选：DSH + Caddy 反向代理（固定 Host，适配动态远程域名）
├── Caddyfile                        # 可选：Caddy 将 Host/Origin 改写为固定内部地址
├── .env.example                     # Compose 环境变量模板
├── auto-update.sh                   # 在 NAS 上定时拉取新镜像，有变化时备份并重建
├── .github/workflows/publish.yml    # GitHub Actions：自动构建并推送多架构镜像到 Docker Hub
├── dockerhub-overview.md            # Docker Hub 仓库页面文案
└── *.md                             # 其他部署、远程访问与排错文档
```

## 镜像内容

- 基础镜像：`node:26.14.0-bookworm-slim`
- DSH：官方 npm 包 `@deepseek-ai/dsh`，默认版本见 `Dockerfile` 的 `DSH_VERSION`
- 额外工具：`pnpm`（供 DSH 插件管理使用）、`git`、`ripgrep`、`bubblewrap`、`procps`
- 环境变量：`DSH_HOME=/data`
- 容器工作目录：`/workspace`
- 容器内监听端口：`3080`

本地构建：

```bash
docker build -t dsh-nas:local \
  --build-arg DSH_VERSION=<version> \
  --build-arg NPM_REGISTRY=https://registry.npmjs.org \
  .
```

## 快速开始

将 `<dockerhub-user>` 换成镜像发布者的 Docker Hub 用户名或命名空间（也可以直接使用自己本地构建的镜像标签 `dsh-nas:local`）。

### 方式一：Docker 命令

```bash
docker run -d \
  --name dsh-nas \
  --restart unless-stopped \
  -p <nas-port>:3080 \
  -e DSH_PUBLIC_URL="http://<nas-lan-ip>:<nas-port>/" \
  -e DSH_TRUSTED_HOST="<nas-lan-ip>:<nas-port>" \
  -v <nas-data-dir>:/data \
  -v <nas-workspace-dir>:/workspace \
  docker.io/<dockerhub-user>/dsh-nas:latest
```

### 方式二：Docker Compose

复制 `.env.example` 为 `.env` 并修改，或直接编辑 `docker-compose.yml` 中的对应值：

```dotenv
# NAS 的局域网 IP 或主机名（主机名也可，但必须与浏览器地址栏一致）
DSH_LAN_HOST=192.168.1.100
# NAS 对外发布的端口
DSH_PORT=3080
# Docker Hub 上的镜像，或本地构建的镜像标签
DSH_IMAGE=docker.io/<dockerhub-user>/dsh-nas:latest
# 可选：DeepSeek API Key，建议留空并在首次进入 Web UI 后填写
DEEPSEEK_API_KEY=
# 可选：时区
TZ=Asia/Shanghai
```

启动：

```bash
cp .env.example .env       # 按需修改
docker compose pull dsh
docker compose up -d --no-build
docker compose logs --tail=100 dsh
```

也可以使用 NAS 的 Docker 图形界面创建容器（以 UGOS 为例，界面按钮名称可能因版本不同）：

| 项目       | 填写内容                                                                                     |
| ---------- | -------------------------------------------------------------------------------------------- |
| 镜像       | `docker.io/<dockerhub-user>/dsh-nas:latest`                                                  |
| 自动重启   | 开启                                                                                         |
| 环境变量   | `DSH_PUBLIC_URL=http://<nas-lan-ip>:<nas-port>/`、`DSH_TRUSTED_HOST=<nas-lan-ip>:<nas-port>` |
| 存储映射 1 | `<NAS 上的专用数据目录>` → `/data`，读写                                                     |
| 存储映射 2 | `<NAS 上的专用项目目录>` → `/workspace`，读写                                                |
| 端口映射   | `<nas-port>` → `3080`，TCP                                                                   |
| 网络模式   | `bridge`                                                                                     |
| 特权模式   | 不要开启                                                                                     |

> 图形界面中不要填 `DSH_LAN_HOST`、`DSH_PORT`，那是 Compose 的 `.env` 变量；图形界面直接填 `DSH_PUBLIC_URL`、`DSH_TRUSTED_HOST`。

## 环境变量

| 变量                | 是否必填 | 说明                                                                                                                                                       |
| ------------------- | --------:| ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `DSH_PUBLIC_URL`    | 是       | 启动日志中登录链接的公开地址，必须带协议与末尾 `/`，例如 `http://<nas-lan-ip>:<nas-port>/` 或 `https://dsh.example.com/`。只影响打印的 URL，不是访问控制。 |
| `DSH_TRUSTED_HOST`  | 是       | 浏览器访问时使用的 `Host`/`Origin`，格式为 `主机名[:端口]`，不带协议、路径与末尾 `/`。必须与浏览器地址栏的主机名和端口一致。                               |
| `DSH_TRUSTED_EXTRA` | 否       | 额外允许的固定访问地址，多个用英文逗号分隔。每项格式为 `主机名` 或 `主机名:端口`，不支持通配符。由 `entrypoint.sh` 转换为多次 `--trusted-host`。           |
| `DSH_HOME`          | 否       | DSH 数据目录，默认 `/data`。                                                                                                                               |
| `DSH_BIND_HOST`     | 否       | 手动指定容器内绑定地址；一般留空，由入口脚本自动识别。                                                                                                     |
| `DEEPSEEK_API_KEY`  | 否       | 可选。建议留空，在 Web UI 的 **设置 → 模型** 中填写。                                                                                                      |
| `TZ`                | 否       | 时区，例如 `Asia/Shanghai`；不设置时容器默认 `UTC`。                                                                                                       |
| `DSH_COMPOSE_FILE`  | 否       | 供 `auto-update.sh` 使用：选择要更新的 Compose 文件，默认 `docker-compose.yml`，远程反代方案设为 `docker-compose.remote.yml`。                             |

## 首次登录

启动日志中会打印类似：

```text
dsh web: http://<nas-lan-ip>:<nas-port>/?token=<一次性token>
```

复制**完整链接（含 `?token=...`）**到浏览器打开，token 会换取签名的会话 Cookie。直接访问不带 token 的根地址返回 `401` 是正常现象。每次容器/DSH 进程重启 token 都会变化，请重新查看日志。

登录后：

1. 打开 **设置 → 模型**，填入 DeepSeek API Key 或配置其他模型提供方。
2. 工作区选择容器内的 `/workspace`。
3. 新建会话即可使用。

## 数据卷

| 容器路径     | 用途                                                                                   |
| ------------ | -------------------------------------------------------------------------------------- |
| `/data`      | `DSH_HOME`：配置、会话、凭据、登录状态、已安装插件。必须持久化，重建容器才不会丢配置。 |
| `/workspace` | 给 Agent 读写的默认工作目录。只挂载专用项目目录，不要挂载整个 NAS 数据卷或敏感目录。   |

## 自动构建与自动更新

- **云端构建**：`.github/workflows/publish.yml` 每 6 小时检查一次 npm 上 `@deepseek-ai/dsh` 的 `latest` 版本。版本不存在时自动构建 `linux/amd64`、`linux/arm64` 镜像，并推送 `:<版本号>` 与 `:latest` 到 Docker Hub。需在 GitHub 仓库 Actions Secrets 中配置 `DOCKERHUB_USERNAME` 与 `DOCKERHUB_TOKEN`，并提前在 Docker Hub 创建公共仓库 `dsh-nas`。
- **NAS 更新**：`auto-update.sh` 读取 Compose 配置与 `.env`，拉取 `DSH_IMAGE` 指向的镜像；仅当镜像 ID 变化时才停止容器、把 `data/` 备份到 `backups/` 并重建容器，否则不重启。可配合 cron 或 NAS 计划任务每 6 小时执行一次，例如：

```cron
17 */6 * * * /bin/sh /path/to/dsh-nas/auto-update.sh >> /path/to/dsh-nas/auto-update.log 2>&1
```

使用远程反代方案时：

```cron
17 */6 * * * DSH_COMPOSE_FILE=docker-compose.remote.yml /bin/sh /path/to/dsh-nas/auto-update.sh >> /path/to/dsh-nas/auto-update.log 2>&1
```

## 反向代理与远程访问

- DSH 校验 `Host`/`Origin`，只接受精确地址，不接受通配符。远程域名会变化时，需要本地反代把 `Host`/`Origin` 改写为固定内部地址（见 `Caddyfile` 与 `docker-compose.remote.yml`），或改用 VPN/固定域名。
- `DSH_PUBLIC_URL` 只是日志公告地址；`DSH_TRUSTED_HOST`/`DSH_TRUSTED_EXTRA` 只决定哪些访问地址被允许，都不等于密码认证。真正保护入口的是 DSH 的启动 token 与会话 Cookie。
- 远程访问建议使用 HTTPS 反向代理或 VPN；不要把明文 DSH 端口直接映射到公网。

更多说明见 [远程访问与动态域名.md](远程访问与动态域名.md)。

## 安全提醒

- DSH 是能在容器内执行命令、修改 `/workspace` 文件的 Agent，登录链接中的 token 与 Cookie 等同于访问凭据，不要公开分享。
- `data/`、`backups/`、`.env` 可能含有 API Key、会话与凭据，不要提交到 git。
- 不要以特权模式运行容器，不要挂载 Docker socket、宿主机根目录或整个 NAS 数据卷。
- 建议使用 VPN 或带强密码、多因素认证的访问方式；不用远程访问时关闭公网入口。
- 升级 DSH 或插件前先备份 `data/`。DSH 开发者预览版可能存在不兼容变更。

## 文档

- [dockerhub-overview.md](dockerhub-overview.md)：Docker Hub 仓库页面中英文说明
- [DockerHub自动构建与NAS自动更新.md](DockerHub自动构建与NAS自动更新.md)：Docker Hub 自动构建、NAS 拉取与自动更新步骤
- [GitHub网页版操作指南.md](GitHub网页版操作指南.md)：只用浏览器的 GitHub 操作步骤
- [上传镜像到仓库.md](上传镜像到仓库.md)：手动推送镜像到镜像仓库的方法
- [远程访问与动态域名.md](远程访问与动态域名.md)：VPN、固定 Host 反向代理、动态域名说明
- [GitHub自动构建与NAS自动更新.md](GitHub自动构建与NAS自动更新.md)：GHCR 方案原理说明（历史备查）

## 上游项目

- DeepSeek Harness：<https://github.com/deepseek-ai/deepseek-harness>
- npm 包：<https://www.npmjs.com/package/@deepseek-ai/dsh>

## 免责声明

本项目为社区自建配方与镜像，与 DeepSeek 官方及绿联（UGREEN）官方无关。DSH 的开发节奏、接口与版本兼容性由其官方决定，自动构建、自动升级或第三方插件可能因上游变化而失效；请自行评估并在升级前备份数据。

---

<a id="english"></a>

# English

An unofficial, multi-architecture image build repository for running the **DeepSeek Harness (DSH) Web UI** in Docker.

Built from the official npm package [`@deepseek-ai/dsh`](https://www.npmjs.com/package/@deepseek-ai/dsh). **It is designed for Docker deployments on NAS devices and has been personally tested and adapted on a UGREEN NAS (UGOS Docker).** It also works on other Linux hosts and NAS devices that support Docker.

> This project is community-maintained and is not an official DeepSeek or UGREEN product. DSH is in developer preview and changes quickly; always back up your data before upgrading.

## Features

- **Made for NAS Docker environments**: DSH cannot bind `0.0.0.0`, so the entrypoint automatically detects the container's own network interface address. A NAS port mapping from a host port to container port `3080` is all you need.
- **Multi-architecture**: publishes `linux/amd64` and `linux/arm64` images for mainstream x86 and ARM NAS devices.
- **Environment-driven access configuration**: `DSH_PUBLIC_URL`, `DSH_TRUSTED_HOST`, and `DSH_TRUSTED_EXTRA` support access through a LAN IP, a fixed domain, or a reverse proxy.
- **Persistent data**: `/data` stores configuration, sessions, credentials, and plugins; `/workspace` maps a dedicated project directory for the agent.
- **Automated builds**: GitHub Actions periodically checks npm for a new DSH `latest` release, builds multi-arch images, and pushes them to Docker Hub.
- **Automated updates on the NAS**: `auto-update.sh` pulls `:latest` on a schedule and does nothing unless the image changed; when it did change, it backs up `data/` and recreates the container.
- **Optional reverse-proxy setup for remote access**: `Caddyfile` and `docker-compose.remote.yml` rewrite `Host`/`Origin` to a fixed internal address when a remote relay hostname changes dynamically.

## Verified in practice

- Deployed and run on a UGREEN NAS under UGOS Docker: the container starts, the Web UI is reachable, and DSH can be used for conversations.
- The full GitHub Actions workflow has been verified: it builds and pushes multi-architecture `amd64` + `arm64` images to Docker Hub.

> Docker UI labels and Docker versions may differ across NAS brands, models, and system versions. This project does not guarantee out-of-the-box support on every device; check the actual logs of your deployment.

## Repository layout

```text
.
├── Dockerfile                       # Builds the DSH image from the official npm package
├── entrypoint.sh                    # Container startup: detects container IP, handles public URL and trusted hosts
├── docker-compose.yml               # Default Compose setup (single container, publishes DSH directly)
├── docker-compose.remote.yml        # Optional: DSH + Caddy for dynamic remote domains with a fixed Host
├── Caddyfile                        # Optional: rewrites Host/Origin to a fixed internal authority
├── .env.example                     # Compose environment template
├── auto-update.sh                   # Scheduled pull; backs up and recreates only when the image changed
├── .github/workflows/publish.yml    # GitHub Actions: build and push multi-arch images to Docker Hub
├── dockerhub-overview.md            # Bilingual copy for the Docker Hub repository page
└── *.md                             # Deployment, remote-access, and troubleshooting docs
```

## Image contents

- Base image: `node:26.14.0-bookworm-slim`
- DSH: official npm package `@deepseek-ai/dsh`; the default version is set by `DSH_VERSION` in `Dockerfile`
- Extra tools: `pnpm` (used by DSH plugin management), `git`, `ripgrep`, `bubblewrap`, `procps`
- Environment: `DSH_HOME=/data`
- Container working directory: `/workspace`
- Container listening port: `3080`

Local build:

```bash
docker build -t dsh-nas:local \
  --build-arg DSH_VERSION=<version> \
  --build-arg NPM_REGISTRY=https://registry.npmjs.org \
  .
```

## Quick start

Replace `<dockerhub-user>` with the Docker Hub username or namespace of the image publisher. You can also use your locally built tag `dsh-nas:local`.

### Option 1: Docker CLI

```bash
docker run -d \
  --name dsh-nas \
  --restart unless-stopped \
  -p <nas-port>:3080 \
  -e DSH_PUBLIC_URL="http://<nas-lan-ip>:<nas-port>/" \
  -e DSH_TRUSTED_HOST="<nas-lan-ip>:<nas-port>" \
  -v <nas-data-dir>:/data \
  -v <nas-workspace-dir>:/workspace \
  docker.io/<dockerhub-user>/dsh-nas:latest
```

### Option 2: Docker Compose

Copy `.env.example` to `.env` and edit it, or edit the corresponding values in `docker-compose.yml`:

```dotenv
# LAN IP or hostname of the NAS (a hostname must match the browser address bar)
DSH_LAN_HOST=192.168.1.100
# Port published on the NAS
DSH_PORT=3080
# Image on Docker Hub, or a locally built tag
DSH_IMAGE=docker.io/<dockerhub-user>/dsh-nas:latest
# Optional: DeepSeek API key; recommended to leave empty and set it in the Web UI
DEEPSEEK_API_KEY=
# Optional: time zone
TZ=Asia/Shanghai
```

Start:

```bash
cp .env.example .env       # edit as needed
docker compose pull dsh
docker compose up -d --no-build
docker compose logs --tail=100 dsh
```

### Option 3: NAS Docker GUI

You can also create the container from the Docker GUI on your NAS. The following uses UGOS as an example; button names vary by version:

| Field                 | Value                                                                                        |
| --------------------- | -------------------------------------------------------------------------------------------- |
| Image                 | `docker.io/<dockerhub-user>/dsh-nas:latest`                                                  |
| Auto restart          | Enabled                                                                                      |
| Environment variables | `DSH_PUBLIC_URL=http://<nas-lan-ip>:<nas-port>/`, `DSH_TRUSTED_HOST=<nas-lan-ip>:<nas-port>` |
| Volume mapping 1      | `<dedicated data directory on NAS>` → `/data`, read/write                                    |
| Volume mapping 2      | `<dedicated project directory on NAS>` → `/workspace`, read/write                            |
| Port mapping          | `<nas-port>` → `3080`, TCP                                                                   |
| Network mode          | `bridge`                                                                                     |
| Privileged mode       | Do not enable                                                                                |

> In the GUI, do not enter `DSH_LAN_HOST` or `DSH_PORT`; those are `.env` variables for Compose. Enter `DSH_PUBLIC_URL` and `DSH_TRUSTED_HOST` directly.

## Environment variables

| Variable            | Required | Description                                                                                                                                                                                                                       |
| ------------------- | --------:| --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `DSH_PUBLIC_URL`    | Yes      | Public base URL printed in the startup login link. Must include the scheme and trailing `/`, for example `http://<nas-lan-ip>:<nas-port>/` or `https://dsh.example.com/`. It only affects the advertised URL, not access control. |
| `DSH_TRUSTED_HOST`  | Yes      | The `Host`/`Origin` used by the browser, as `hostname[:port]`, without scheme, path, or trailing `/`. It must match the hostname and port in the address bar.                                                                     |
| `DSH_TRUSTED_EXTRA` | No       | Additional fixed allowed authorities, comma-separated. Each entry is `hostname` or `hostname:port`; wildcards are not supported. `entrypoint.sh` turns these into repeated `--trusted-host` arguments.                            |
| `DSH_HOME`          | No       | DSH data directory; defaults to `/data`.                                                                                                                                                                                          |
| `DSH_BIND_HOST`     | No       | Overrides the container bind address. Usually leave empty so the entrypoint auto-detects it.                                                                                                                                      |
| `DEEPSEEK_API_KEY`  | No       | Optional. Recommended to leave empty and enter it in the Web UI under **Settings → Models**.                                                                                                                                      |
| `TZ`                | No       | Time zone, for example `Asia/Shanghai`; defaults to `UTC` in the container when unset.                                                                                                                                            |
| `DSH_COMPOSE_FILE`  | No       | Used by `auto-update.sh` to choose the Compose file. Defaults to `docker-compose.yml`; set to `docker-compose.remote.yml` for the reverse-proxy setup.                                                                            |

## First login

Startup logs print a line like:

```text
dsh web: http://<nas-lan-ip>:<nas-port>/?token=<one-time-token>
```

Open the **complete URL (including `?token=...`)** in a browser. The token is exchanged for a signed session cookie. Opening the root URL without a token returns `401` by design. A new token is generated whenever the DSH process or container restarts; check the logs again.

After logging in:

1. Open **Settings → Models** and enter a DeepSeek API key or configure another model provider.
2. Select `/workspace` as the workspace.
3. Start a new session.

## Volumes

| Container path | Purpose                                                                                                                                               |
| -------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `/data`        | `DSH_HOME`: configuration, sessions, credentials, login state, and installed plugins. Persist it so recreating the container keeps your setup.        |
| `/workspace`   | Default working directory for the agent. Mount only a dedicated project directory here; never mount an entire NAS data volume or sensitive directory. |

## Automated build and update

- **Cloud build**: `.github/workflows/publish.yml` checks npm's `latest` version of `@deepseek-ai/dsh` every 6 hours. If that version has not been published yet, it builds `linux/amd64` and `linux/arm64` images and pushes `:<version>` and `:latest` to Docker Hub. Configure `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` as GitHub Actions Secrets and create a public `dsh-nas` repository on Docker Hub first.
- **NAS update**: `auto-update.sh` reads the Compose configuration and `.env`, then pulls the image referenced by `DSH_IMAGE`. Only when the image ID changed does it stop the container, back up `data/` to `backups/`, and recreate the container; otherwise it does not restart anything. Schedule it every 6 hours with cron or the NAS task scheduler, for example:

```cron
17 */6 * * * /bin/sh /path/to/dsh-nas/auto-update.sh >> /path/to/dsh-nas/auto-update.log 2>&1
```

With the reverse-proxy setup:

```cron
17 */6 * * * DSH_COMPOSE_FILE=docker-compose.remote.yml /bin/sh /path/to/dsh-nas/auto-update.sh >> /path/to/dsh-nas/auto-update.log 2>&1
```

## Reverse proxy and remote access

- DSH validates `Host`/`Origin` and accepts exact authorities only, not wildcards. If the remote hostname changes, rewrite `Host`/`Origin` to a fixed internal authority with a local reverse proxy (see `Caddyfile` and `docker-compose.remote.yml`), or use a VPN or a fixed domain.
- `DSH_PUBLIC_URL` only advertises the URL; `DSH_TRUSTED_HOST`/`DSH_TRUSTED_EXTRA` only decide which authorities are allowed. None of them is a password. Access is protected by DSH's process token and session cookie.
- Prefer an HTTPS reverse proxy or a VPN for remote access. Never publish the plain HTTP DSH port directly to the public internet.

See [远程访问与动态域名.md](远程访问与动态域名.md) for details (Chinese document).

## Security notes

- DSH is an agent that can execute commands in its container and modify files in `/workspace`. The token in the login link and the session cookie are access credentials; do not share them publicly.
- `data/`, `backups/`, and `.env` may contain API keys, sessions, and credentials. Do not commit them to git.
- Do not run the container in privileged mode, and do not mount the Docker socket, the host root filesystem, or entire NAS data volumes.
- Prefer a VPN or an access gateway with a strong password and multi-factor authentication. Disable public access when you do not need remote access.
- Back up `data/` before upgrading DSH or plugins. The DSH developer preview may include breaking changes.

## Documentation

- [dockerhub-overview.md](dockerhub-overview.md): bilingual text for the Docker Hub repository page
- [DockerHub自动构建与NAS自动更新.md](DockerHub自动构建与NAS自动更新.md): Docker Hub automated build, NAS pull, and auto-update steps
- [GitHub网页版操作指南.md](GitHub网页版操作指南.md): browser-only GitHub setup guide
- [上传镜像到仓库.md](上传镜像到仓库.md): manually pushing the image to a registry
- [远程访问与动态域名.md](远程访问与动态域名.md): VPN, fixed-Host reverse proxy, and dynamic-domain notes
- [GitHub自动构建与NAS自动更新.md](GitHub自动构建与NAS自动更新.md): GHCR approach (historical reference)

## Upstream

- DeepSeek Harness: <https://github.com/deepseek-ai/deepseek-harness>
- npm package: <https://www.npmjs.com/package/@deepseek-ai/dsh>

## Disclaimer

This repository is a community-built recipe and image, not affiliated with DeepSeek or UGREEN. DSH's release cadence, interfaces, and compatibility are controlled upstream; automated builds, automated upgrades, or third-party plugins may break when upstream changes. Evaluate the risks yourself and back up your data before upgrading.


## 免责声明

本仓库为社区自建配方，与 DeepSeek 官方无关。DSH 的开发节奏与版本兼容性由其官方决定，自动构建或自动升级可能因上游变化而失败；请自行评估并在升级前备份数据。
