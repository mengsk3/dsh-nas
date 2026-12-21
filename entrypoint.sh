#!/usr/bin/env bash
# 启动 DSH Web UI。
#
set -euo pipefail

PORT="${DSH_CONTAINER_PORT:-3080}"

if [[ -n "${DSH_BIND_HOST:-}" ]]; then
  BIND_HOST="${DSH_BIND_HOST}"
else
  # 用 node 取第一个非回环 IPv4，避免依赖 iproute2/hostname 命令
  BIND_HOST="$(node -e '
    const os = require("node:os");
    for (const list of Object.values(os.networkInterfaces())) {
      for (const a of list || []) {
        if (a.family === "IPv4" && !a.internal) {
          process.stdout.write(a.address);
          process.exit(0);
        }
      }
    }
    process.exit(1);
  ')"
fi

: "${DSH_PUBLIC_URL:?请设置 DSH_PUBLIC_URL（例如 http://NAS的局域网IP:端口/ 或反向代理的 https 地址）}"
: "${DSH_TRUSTED_HOST:?请设置 DSH_TRUSTED_HOST（例如 NAS的局域网IP:端口 或反向代理域名）}"
mkdir -p "${DSH_HOME}"

ARGS=(web --host "${BIND_HOST}" --port "${PORT}" --no-open
  --public-url "${DSH_PUBLIC_URL}" --trusted-host "${DSH_TRUSTED_HOST}")

if [[ -n "${DSH_TRUSTED_EXTRA:-}" ]]; then
  IFS=',' read -ra EXTRA_HOSTS <<< "${DSH_TRUSTED_EXTRA}"
  for raw_host in "${EXTRA_HOSTS[@]}"; do
    extra_host="${raw_host//[[:space:]]/}"
    [[ -z "${extra_host}" ]] && continue
    ARGS+=(--trusted-host "${extra_host}")
  done
fi

echo "[entrypoint] DSH_HOME=${DSH_HOME}  bind=${BIND_HOST}:${PORT}  cwd=$(pwd)  public=${DSH_PUBLIC_URL}  trusted=${DSH_TRUSTED_HOST}${DSH_TRUSTED_EXTRA:+ ${DSH_TRUSTED_EXTRA}}"

exec dsh "${ARGS[@]}" "$@"
