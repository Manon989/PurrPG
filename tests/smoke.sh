set -eu
f="$(cd "$(dirname "$0")/.." && pwd)/pg-install.sh"
bash -n "$f"
root=$(mktemp -d)
export root
trap 'rm -rf -- "$root"' EXIT
export HOME=$root/home PREFIX=$root/usr
mkdir -p "$HOME" "$PREFIX/bin"
echo mock > "$root/aistudio2api"
tar -czf "$root/pkg" -C "$root" aistudio2api
# 测试副本中使用模拟发行包的哈希，生产脚本中的官方哈希保持不变。
mock_hash=$(sha256sum "$root/pkg" | cut -d" " -f1)
sed "s/^hash=sha256:[0-9a-f]\\{64\\}$/hash=sha256:$mock_hash/" "$f" > "$root/install.sh"
f="$root/install.sh"
grep -Fxq "hash=sha256:$mock_hash" "$f"
dpkg(){ echo aarch64; }
pkg(){ :; }
proot-distro(){ echo "$1" >> "$root/calls"; }
curl(){ local to=${!#}; [[ "$to" == */pkg.gz ]] || return 1; cp "$root/pkg" "$to"; }
export -f dpkg pkg proot-distro curl
mkdir "$HOME/pg-test"
if bash "$f"; then exit 1; fi
rmdir "$HOME/pg-test"
cp "$root/pkg" "$root/backup"
echo oops >> "$root/pkg"
if bash "$f"; then exit 1; fi
test ! -e "$HOME/pg-test/.env"
mv "$root/backup" "$root/pkg"
bash "$f"
key=$(bash "$PREFIX/bin/pg" key)
test ${#key} -eq 64
bash "$f"
test "$key" = "$(bash "$PREFIX/bin/pg" key)"
test "$(wc -l < "$root/calls")" -eq 2
echo PASS
