#!/bin/sh
# 在 NAS 上定时执行：拉取 DSH_IMAGE 指向的最新镜像；只有镜像真的变了才备份数据并重建容器。
# 用法：chmod +x auto-update.sh && sudo ./auto-update.sh
# 建议 root 的 cron 每 6 小时执行一次，见同目录《GitHub自动构建与NAS自动更新.md》。
set -eu
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:${PATH:-}"

# 切到脚本所在目录（即 dsh-nas 目录，含 docker-compose.yml、.env、data/）
cd "$(dirname "$0")"
umask 077

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

# 从 compose 配置（含 .env 的 DSH_IMAGE）解析当前服务使用的完整镜像名
IMAGE="$(docker compose config --images 2>/dev/null | head -n 1)"
if [ -z "${IMAGE}" ]; then
  log "ERROR: 无法从 docker compose 配置解析镜像名，请检查 .env 与 docker-compose.yml"
  exit 1
fi

BEFORE="$(docker image inspect --format '{{.Id}}' "${IMAGE}" 2>/dev/null || true)"

log "Checking ${IMAGE} ..."
if ! docker compose pull dsh; then
  log "ERROR: 拉取镜像失败，本次不更新（继续使用当前容器）"
  exit 1
fi

AFTER="$(docker image inspect --format '{{.Id}}' "${IMAGE}" 2>/dev/null || true)"
if [ -z "${AFTER}" ]; then
  log "ERROR: 拉取后仍找不到镜像 ${IMAGE}"
  exit 1
fi

if [ "${BEFORE}" = "${AFTER}" ]; then
  log "已是最新镜像，无需重启容器"
  exit 0
fi

log "发现新镜像：${BEFORE:-<none>} -> ${AFTER}"

# 保留最近 30 天的升级前数据备份；备份包含凭据与会话，目录权限仅 root 可读
mkdir -p backups
if [ -d data ]; then
  log "更新前停止容器并备份 data/"
  docker compose stop dsh || true
  STAMP="$(date '+%Y%m%d-%H%M%S')"
  tar -czf "backups/data-${STAMP}.tgz" data
  log "备份已写入 backups/data-${STAMP}.tgz"
fi
find backups -type f -name 'data-*.tgz' -mtime +30 -delete 2>/dev/null || true

log "用新镜像重建并启动容器"
docker compose up -d --no-build dsh
docker compose ps dsh || true

echo
echo "===== 请到日志里复制带 token 的登录链接（若浏览器仍保持登录可忽略）====="
echo "docker logs dsh-nas 2>&1 | grep 'dsh web:'"
log "Update finished"
