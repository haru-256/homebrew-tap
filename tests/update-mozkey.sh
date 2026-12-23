#!/bin/bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir Casks
export PATH="$tmp:$PATH"
export tag=v1.10.0
export checksum=ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad

cat > curl <<'EOF'
#!/bin/bash
case "${!#}" in
    https://api.github.com/repos/koyasi777/mozkey/releases/latest)
        printf '{"tag_name":"%s","prerelease":false,"draft":false}\n' "$tag" ;;
    https://github.com/koyasi777/mozkey/releases/download/v1.10.0/SHA256SUMS.txt)
        printf '%064d  Mozkey_v1.10.0_windows_x64.msi\n' 0
        printf '%s  Mozkey_v1.10.0_macos_universal.pkg%s\n' "$checksum" "${suffix:-}" ;;
    https://github.com/koyasi777/mozkey/releases/download/v1.10.0/Mozkey_v1.10.0_macos_universal.pkg)
        printf abc ;;
    *) exit 22 ;;
esac
EOF
chmod +x curl

cat > original <<'EOF'
cask "mozkey" do
  version "1.9.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"
end
EOF
cat > expected <<EOF
cask "mozkey" do
  version "1.10.0"
  sha256 "$checksum"
end
EOF

cask=Casks/mozkey.rb
update="$root/scripts/update-mozkey.sh"
cp original "$cask"
"$update"
diff -u expected "$cask"

"$update"
tag=v1.9.0 "$update"
diff -u expected "$cask"

cp original "$cask"
if checksum="$(printf '%064d' 1)" "$update"; then
    echo 'SHA-256 が一致しないのに更新に成功した' >&2
    exit 1
fi
diff -u original "$cask"
if tag=v1.10.0-rc1 "$update"; then
    echo '正式版以外のタグを受け付けた' >&2
    exit 1
fi
diff -u original "$cask"
if suffix=' extra' "$update"; then
    echo 'ファイル名の後ろに余分な列がある行を受け付けた' >&2
    exit 1
fi
diff -u original "$cask"
