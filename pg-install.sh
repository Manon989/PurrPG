#!/data/data/com.termux/files/usr/bin/bash
# 安卓 Termux ARM64 | AIStudio2API v0.3.16 | 新装测试版
set -Eeuo pipefail
die(){ echo "已停止：$*" >&2; exit 1; }
stage=环境检查
trap 'echo "失败阶段：$stage（第 $LINENO 行）。检查上方报错后可重新运行。请勿分享密钥。" >&2' ERR
command -v pkg >/dev/null && [[ -n "${PREFIX:-}" ]] || die "请在 Termux 主界面运行。"
[[ $(dpkg --print-architecture) == aarch64 ]] || die "需要 64 位 ARM 版 Termux。"
dir="$HOME/pg-test"
pg="$PREFIX/bin/pg"
marker=Manon-PG-v0316-1
if [[ -e "$pg" || -L "$pg" ]]; then
  if [[ -f "$pg" ]] && grep -Fxq "# $marker" "$pg"; then
    echo "已安装。输入 pg 启动，pg key 查看密钥。"
    exit 0
  fi
  die "已有其他 pg 命令，保留原安装。"
fi
[[ ! -L "$dir" ]] || die "pg-test 是链接。"
if [[ -e "$dir" ]]; then
  [[ -f "$dir/.installer" ]] && grep -Fxq "$marker" "$dir/.installer" || die "已有 pg-test 目录，未改动。请勿删除旧配置。"
else
  mkdir -m 700 "$dir"
  echo "$marker" > "$dir/.installer"
fi
tmp=$(mktemp -d "$dir/.install.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
stage="1/4 Termux 依赖"; echo "$stage"
pkg update -y
pkg install -y proot-distro curl jq tar gzip coreutils
stage="2/4 下载和校验 PG"; echo "$stage"
repo=Mag1cFall/AIStudio2API
asset=aistudio2api-v0.3.16-linux-arm64.tar.gz
fetch(){ curl --proto '=https' --proto-redir '=https' -fSL --retry 3 --connect-timeout 25 "$1" -o "$2"; }
fetch "https://api.github.com/repos/$repo/releases/tags/v0.3.16" "$tmp/meta"
hash=$(jq -r --arg a "$asset" '.assets[] | select(.name==$a) | .digest // empty' "$tmp/meta")
[[ "$hash" =~ ^sha256:[0-9a-f]{64}$ ]] || die "GitHub 未返回对应 ARM64 包的 SHA256，未安装程序。"
fetch "https://github.com/$repo/releases/download/v0.3.16/$asset" "$tmp/pkg.gz"
printf '%s  %s\n' "${hash#sha256:}" "$tmp/pkg.gz" | sha256sum -c -
member=$(tar -tzf "$tmp/pkg.gz" | grep -E '^(\./)?([A-Za-z0-9._-]+/)*aistudio2api$')
[[ "$member" != *$'\n'* ]] || die "压缩包结构不符。"
tar -xOzf "$tmp/pkg.gz" -- "$member" > "$tmp/app"
[[ -s "$tmp/app" ]] || die "程序文件为空。"
chmod 700 "$tmp/app"
stage="3/4 独立 Debian 12 环境"; echo "$stage"
guest(){ proot-distro login --isolated manon-pg12 -- /bin/sh -ec "$1"; }
if [[ ! -f "$dir/.debian" ]]; then
  proot-distro install debian:bookworm --name manon-pg12
  touch "$dir/.debian"
fi
guest '
. /etc/os-release
test "$ID" = debian && test "$VERSION_ID" = 12 || exit 1
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates libgtk-3-0 libasound2 libx11-xcb1 xvfb xauth libnss3 libgbm1 libdbus-glib-1-2 fonts-noto-cjk
command -v Xvfb
mkdir -p /mnt/pg-test'
stage="4/4 本地配置和启动命令"; echo "$stage"
umask 077
if [[ ! -e "$dir/.env" && ! -L "$dir/.env" ]]; then
  key=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')
  [[ ${#key} == 64 ]] || die "生成密钥失败。"
  cat > "$tmp/env" <<CONFIG
LISTEN_ADDR=127.0.0.1:2048
PREVIEW_LISTEN_ADDR=127.0.0.1:2050
REQUEST_BODY_LOG=false
LOG_FILE=false
AUTO_START=false
UPSTREAM_CHANNELS=playground
BUILD_CHAT_MODELS=false
DISCOVER_HIDDEN_MODELS=false
SEARCH_MODEL_ALIASES=false
MODEL_MAPPING=
HIDE_MODELS=antigravity-preview-09-2026,antigravity-preview-09-2026-search
PROXY_API_KEY=$key
CONFIG
  mv -n "$tmp/env" "$dir/.env"
fi
if [[ -e "$dir/aistudio2api" ]]; then
  [[ $(sha256sum < "$tmp/app") == $(sha256sum < "$dir/aistudio2api") ]] || die "已有不同版本的程序。"
else
  mv -n "$tmp/app" "$dir/aistudio2api"
fi
cat > "$tmp/pg" <<'LAUNCH'
#!/data/data/com.termux/files/usr/bin/bash
# Manon-PG-v0316-1
set -eu
case "${1:-start}" in
  key) sed -n 's/^PROXY_API_KEY=//p' "$HOME/pg-test/.env" ;;
  start)
    echo "服务就绪后打开 http://127.0.0.1:2048 ，按 Ctrl+C 停止。"
    exec proot-distro login --isolated --bind "$HOME/pg-test:/mnt/pg-test" manon-pg12 -- /bin/sh -ec 'cd /mnt/pg-test && exec ./aistudio2api -listen 127.0.0.1:2048' ;;
  *) echo 'pg 启动 | pg key 显示私密密钥' ;;
esac
LAUNCH
bash -n "$tmp/pg"
chmod 700 "$tmp/pg"
mv -n "$tmp/pg" "$pg"
echo "安装完成。输入 pg 启动，另开 Termux 会话输入 pg key 查看密钥，请勿截图分享。"

