#!/data/data/com.termux/files/usr/bin/bash
# PurrPG: 在酒馆原有 start.sh 中添加可选后台启动 PG 的逻辑。
set -euo pipefail
die(){ printf 'PurrPG: %s\n' "$*" >&2; exit 1; }
target=./start.sh
backup=./start.sh.purrpg-backup
[[ -f "$target" && ! -L "$target" ]] || die '请先进入酒馆目录（需要普通文件 start.sh）。'
[[ -n "${PREFIX:-}" && -x "$PREFIX/bin/pg" ]] || die '请先在 Termux 安装 PG，确认 pg 命令可用。'
if grep -Fxq '# BEGIN PurrPG linked startup' "$target"; then
  echo '已经关联，无需重复配置。'
  exit 0
fi
[[ ! -e "$backup" && ! -L "$backup" ]] || die '已有 start.sh.purrpg-backup，请保留它并检查当前启动文件。'
IFS= read -r first < "$target" || die '无法读取 start.sh。'
[[ "$first" =~ ^\#!.*(bash|sh)([[:space:]]|$) ]] || die '不支持这个 start.sh 的解释器，请先检查原文件。'
bash -n "$target" || die '原 start.sh 语法检查失败。'
if ! command -v flock >/dev/null 2>&1; then
  pkg install -y util-linux
fi
command -v flock >/dev/null 2>&1 || die 'flock 不可用。'
tmp=$(mktemp .start.sh.purrpg.XXXXXXXX)
trap 'rm -f -- "$tmp"' EXIT
{
  printf '%s\n' "$first"
  cat <<'BLOCK'
# BEGIN PurrPG linked startup
if [ -x "${PREFIX:-}/bin/pg" ] && [ -d "$HOME/pg-test" ] && command -v flock >/dev/null 2>&1; then
  if ! curl --noproxy '*' -s --max-time 2 -o /dev/null http://127.0.0.1:2048; then
    (
      umask 077
      nohup flock -n "$HOME/pg-test/.linked-start.lock" "$PREFIX/bin/pg" </dev/null >>"$HOME/pg-test/linked-start.log" 2>&1 &
    )
    echo 'PurrPG：已请求后台启动，管理面板为 http://127.0.0.1:2048'
  fi
fi
# END PurrPG linked startup
BLOCK
  tail -n +2 "$target"
} > "$tmp"
bash -n "$tmp" || die '关联后的脚本语法检查失败。'
chmod --reference="$target" "$tmp"
cp -p -- "$target" "$backup"
mv -- "$tmp" "$target"
echo '关联完成！今后 ./start.sh 会同时启动 PG 和酒馆。'
echo 'PG 后台独立运行；需要取消关联时，请保留后来编辑的内容并参考备份 start.sh.purrpg-backup。'

