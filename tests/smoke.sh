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
jq -n --arg h "$(sha256sum "$root/pkg"|cut -d' ' -f1)" '{assets:[{name:"aistudio2api-v0.3.16-linux-arm64.tar.gz",digest:("sha256:"+$h)}]}' > "$root/meta"
dpkg(){ echo aarch64; }
pkg(){ :; }
proot-distro(){ echo "$1" >> "$root/calls"; }
curl(){ local to=${!#}; if [[ $to == */meta ]]; then cp "$root/meta" "$to"; else cp "$root/pkg" "$to"; fi; }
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
