#!/bin/sh
# 启动 DSH Web UI。
#
# 安全模型要点：
# 1. DSH 的 --host 不接受 0.0.0.0 / :: 这类通配地址，只接受本机某个具体网卡地址。
#    容器里绑定容器自己的 IPv4，再由 Docker 端口映射把 NAS 上的端口转发进来。
# 2. 浏览器地址栏用的是 NAS 的局域网 IP（Host 头也是它），它不是监听器绑定的容器 IP，
#    所以必须通过 --trusted-host 明确信任；否则页面能打开但 API 会 403。
# 3. --public-url 只负责让启动日志打印出浏览器能直接打开的地址（含一次性 token），
#    它不是访问控制，真正的访问控制靠启动 token + 签名 Cookie + Host/Origin 校验。
set -eu

PORT="${DSH_CONTAINER_PORT:-3080}"

if [ -n "${DSH_BIND_HOST:-}" ]; then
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

: "${DSH_PUBLIC_URL:?请在 .env 里设置 DSH_LAN_HOST（NAS 的局域网 IP）}"
: "${DSH_TRUSTED_HOST:?请在 .env 里设置 DSH_LAN_HOST（NAS 的局域网 IP）}"
mkdir -p "${DSH_HOME}"

echo "[entrypoint] DSH_HOME=${DSH_HOME}  bind=${BIND_HOST}:${PORT}  cwd=$(pwd)  public=${DSH_PUBLIC_URL}  trusted=${DSH_TRUSTED_HOST}"

exec dsh web \
  --host "${BIND_HOST}" \
  --port "${PORT}" \
  --no-open \
  --public-url "${DSH_PUBLIC_URL}" \
  --trusted-host "${DSH_TRUSTED_HOST}" \
  "$@"
