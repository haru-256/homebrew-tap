#!/bin/bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir Casks
export PATH="$tmp:$PATH"
export version=1.10.0
export checksum=ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad

cat > curl <<'MOCK'
#!/bin/bash
set -eu
url="https://exner.jp/download/$version/exner-ime-$version-macos-arm64.dmg"
case "${!#}" in
    https://exner.jp/download/latest.json)
        printf '%s\n' "$@" > manifest-arguments
        jq -cn --arg version "$version" --arg url "$url${url_suffix:-}" --arg sha "$checksum" \
            --argjson schema "${schema:-1}" \
            '{schema: $schema, version: $version, files: {"macos-arm64": {url: $url, sha256: $sha, size: 511126266}}}'
        exit "${manifest_status:-0}" ;;
    "$url")
        printf '%s\n' "$@" > download-arguments
        printf '%s\n' "$url" >> downloads
        if [[ -n "${update_stderr:-}" ]]; then
            cp "$update_stderr" stderr-before-download
        fi
        printf abc
        exit "${download_status:-0}" ;;
    *) exit 22 ;;
esac
MOCK
chmod +x curl

cat > original <<'CASK'
cask "exner" do
  version "1.9.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://exner.jp/download/#{version}/exner-ime-#{version}-macos-arm64.dmg"
end
CASK
sed -e 's/1\.9\.0/1.10.0/' -e "s/0000000000000000000000000000000000000000000000000000000000000000/$checksum/" \
    original > expected

cask=Casks/exner.rb
update="$root/scripts/update-exner.sh"
cp original "$cask"
update_stderr="$tmp/update-stderr" "$update" 2> update-stderr
diff -u expected "$cask"
[[ $(wc -l < downloads) -eq 1 ]]
grep -Fq '1.10.0' stderr-before-download
grep -Fq '511.1 MB' stderr-before-download
for arguments in manifest-arguments download-arguments; do
    grep -Fxq -- --connect-timeout "$arguments"
    grep -Fxq -- --max-time "$arguments"
done

: > downloads
"$update"
version=1.9.0 "$update"
diff -u expected "$cask"
[[ ! -s downloads ]]

reject_update() {
    local reason="$1"
    shift
    if "$@"; then
        echo "$reason を検出できませんでした。" >&2
        exit 1
    fi
    diff -u original "$cask"
}

cp original "$cask"
reject_update '配布情報の取得失敗' env manifest_status=22 "$update"
reject_update '未知のスキーマ' env schema=2 "$update"
reject_update '正式版以外のバージョン' env version=1.10.0-rc1 "$update"
reject_update '先頭にゼロが付いたバージョン' env version=1.010.0 "$update"
reject_update 'Cask と異なる URL' env url_suffix='?mirror=1' "$update"
reject_update '不正な SHA-256' env checksum=bad "$update"
reject_update '同じバージョンでの SHA-256 の変更' env version=1.9.0 "$update"
[[ ! -s downloads ]]

reject_update 'DMG の取得失敗' env download_status=22 "$update"
reject_update 'DMG の取得タイムアウト' env download_status=28 "$update"
reject_update 'DMG の SHA-256 の不一致' env checksum="$(printf '%064d' 1)" "$update"
