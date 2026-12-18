# 在 Docker 里运行 DSH Web UI（dsh web）——面向绿联 NAS 等 Linux Docker 主机。
# DSH 官方目前只提供 npm 包，没有官方 Docker 镜像；这里用官方包 @deepseek-ai/dsh 自建。
FROM node:26.14.0-bookworm-slim

# 想升级/固定版本时改这里；用 `npm view @deepseek-ai/dsh version` 查当前最新版。
ARG DSH_VERSION=0.3.0-rc.3
# 国内网络默认走 npmmirror；能直连官方源可改成 https://registry.npmjs.org
ARG NPM_REGISTRY=https://registry.npmmirror.com

ENV DSH_HOME=/data \
    NPM_CONFIG_REGISTRY=${NPM_REGISTRY} \
    NPM_CONFIG_FUND=false \
    NPM_CONFIG_AUDIT=false \
    NPM_CONFIG_UPDATE_NOTIFIER=false

# git / ripgrep 是编码类 Agent 常用依赖；bubblewrap 是 DSH 在 Linux 上的沙箱后端之一；
# ca-certificates 保证访问 HTTPS 服务（模型 API、插件源）时证书校验正常。
RUN apt-get update \
 && apt-get install -y --no-install-recommends git ca-certificates ripgrep bubblewrap procps \
 && rm -rf /var/lib/apt/lists/*

# 安装 DSH CLI（会一并装上 dsh-web-app 等内置组合包）。
# pnpm 供 `dsh plugin` 管理插件使用；显式允许 pnpm 的安装脚本以准备其平台二进制。
RUN npm install --global "@deepseek-ai/dsh@${DSH_VERSION}" \
 && npm install --global --allow-scripts=pnpm pnpm \
 && npm cache clean --force \
 && dsh --version \
 && pnpm --version

COPY entrypoint.sh /usr/local/bin/dsh-entrypoint.sh
RUN chmod 755 /usr/local/bin/dsh-entrypoint.sh

# 容器内工作目录：DSH 默认把当前目录作为工作区根。
WORKDIR /workspace

EXPOSE 3080

ENTRYPOINT ["/usr/local/bin/dsh-entrypoint.sh"]
