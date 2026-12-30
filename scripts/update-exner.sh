#!/bin/bash
set -euo pipefail

cask=Casks/exner.rb
current=$(sed -nE 's/^  version "([^"]+)"$/\1/p' "$cask")
current_sha=$(sed -nE 's/^  sha256 "([^"]+)"$/\1/p' "$cask")
url_template=$(sed -nE 's/^  url "([^"]+)"$/\1/p' "$cask")
if [[ ! "$current_sha" =~ ^[0-9a-f]{64}$ ||
    "$url_template" != 'https://exner.jp/download/#{version}/exner-ime-#{version}-macos-arm64.dmg' ]]; then
    echo 'Exner の Cask に想定した SHA-256 または URL がありません。' >&2
    exit 1
fi

curl_opts=(-fSL --proto '=https' --proto-redir '=https' --connect-timeout 10)
release=$(curl "${curl_opts[@]}" -s --max-time 30 --retry 3 https://exner.jp/download/latest.json |
    jq -ser --arg current "$current" --arg template "$url_template" '
        def version:
            if type == "string" and test("\\A(0|[1-9][0-9]*)(\\.(0|[1-9][0-9]*)){2}\\z") then
                # 桁数と文字列で比較し、数値変換による丸めを避ける。
                split(".") | map([length, .])
            else
                error("Exner のバージョン表記が不正です。")
            end;
        if length != 1 or .[0].schema != 1 then error("Exner の配布情報の形式が不正です。") else .[0] end |
        (.version | version) as $latest_parts |
        ($current | version) as $current_parts |
        .files["macos-arm64"] as $file |
        .version as $latest |
        if $file.url != ($template | split("#{version}") | join($latest)) or
            ($file.sha256 | type != "string" or (test("\\A[0-9a-f]{64}\\z") | not)) then
            error("Exner の macOS 版の URL または SHA-256 が不正です。")
        else
            [$latest, $file.url, $file.sha256,
                (if ($file.size | type) == "number" and $file.size > 0 then $file.size else 0 end),
                (if $latest_parts > $current_parts then "upgrade" else "skip" end)] |
            @tsv
        end
    ')
IFS=$'\t' read -r latest url expected size action <<< "$release"

if [[ "$action" == skip ]]; then
    if [[ "$latest" == "$current" && "$expected" != "$current_sha" ]]; then
        echo "Exner $current の SHA-256 が Cask と一致しません。" >&2
        exit 1
    fi
    echo 'Exner の Cask に更新はありません。'
    exit 0
fi

size_label=$(LC_ALL=C awk -v bytes="$size" 'BEGIN { if (bytes > 0) printf "（%.1f MB）", bytes / 1000000 }')
echo "Exner $latest の DMG${size_label}をダウンロードしています。" >&2
progress=--silent
if [[ -t 2 ]]; then
    progress=--progress-bar
fi
work=$(mktemp -d "Casks/.exner.XXXXXX")
mountpoint="$PWD/$work/mount"
mounted=false
cleanup() {
    if [[ "$mounted" == true ]]; then
        hdiutil detach "$mountpoint" >/dev/null || return 1
    fi
    rm -rf "$work"
}
trap cleanup EXIT
curl "${curl_opts[@]}" "$progress" --max-time 600 "$url" > "$work/exner.dmg"
actual=$(shasum -a 256 "$work/exner.dmg" | awk '{print $1}')
if [[ "$actual" != "$expected" ]]; then
    echo "Exner $latest の DMG の SHA-256 が一致しません。" >&2
    exit 1
fi

hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$mountpoint" "$work/exner.dmg" >/dev/null
mounted=true
find "$mountpoint" -name '*.pkg' -print0 > "$work/packages"
packages=()
while IFS= read -r -d '' path; do
    packages+=("$path")
done < "$work/packages"
if [[ ${#packages[@]} != 1 || ! -f "${packages[0]}" || -L "${packages[0]}" ]]; then
    echo 'DMG 内の PKG を一つに特定できません。' >&2
    exit 1
fi
relative=${packages[0]#"$mountpoint/"}
app=${relative%%/*}
# DMG 由来の名前を Ruby の文字列に埋め込むため、使用できる文字を制限する。
if [[ "$relative" != "$app/Contents/Resources/exner-ime-$latest-macos-arm64.pkg" ]] ||
    ! jq -en --arg app "$app" '$app | test("\\AExner [A-Za-z0-9 一-龯ぁ-んァ-ヶー.-]+\\.app\\z")' >/dev/null; then
    echo 'Exner の PKG のパスが想定した形式と異なります。' >&2
    exit 1
fi
pkgutil --expand "${packages[0]}" "$work/expanded"
hdiutil detach "$mountpoint" >/dev/null
mounted=false
info=("$work"/expanded/*.pkg/PackageInfo)
expected_id=$(sed -nE 's/^  uninstall pkgutil: "([^"]+)"$/\1/p' "$cask")
if [[ ${#info[@]} != 1 || ! -f "${info[0]}" || -z "$expected_id" ||
      $(xmllint --nonet --xpath 'string(/pkg-info/@identifier)' "${info[0]}") != "$expected_id" ||
      $(xmllint --nonet --xpath 'string(/pkg-info/@version)' "${info[0]}") != "$latest" ]]; then
    echo 'Exner のパッケージ ID またはバージョンを確認できません。' >&2
    exit 1
fi

pkg="$app/Contents/Resources/exner-ime-#{version}-macos-arm64.pkg"
tmp="$work/exner.rb"
sed -E -e "s/^  version \".*\"$/  version \"$latest\"/" \
       -e "s/^  sha256 \".*\"$/  sha256 \"$actual\"/" \
       -e "s|^  pkg \".*\"$|  pkg \"$pkg\"|" "$cask" > "$tmp"
grep -Fxq "  version \"$latest\"" "$tmp"
grep -Fxq "  sha256 \"$actual\"" "$tmp"
grep -Fxq "  pkg \"$pkg\"" "$tmp"
chmod 644 "$tmp"
mv "$tmp" "$cask"
echo "Exner を $current から $latest に更新しました。"
