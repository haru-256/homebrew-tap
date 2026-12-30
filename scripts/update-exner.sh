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
actual=$(curl "${curl_opts[@]}" "$progress" --max-time 600 "$url" | shasum -a 256 | awk '{print $1}')
if [[ "$actual" != "$expected" ]]; then
    echo "Exner $latest の DMG の SHA-256 が一致しません。" >&2
    exit 1
fi

tmp=$(mktemp "$cask.XXXXXX")
trap 'rm -f "$tmp"' EXIT
sed -E -e "s/^  version \".*\"$/  version \"$latest\"/" \
       -e "s/^  sha256 \".*\"$/  sha256 \"$actual\"/" "$cask" > "$tmp"
grep -Fxq "  version \"$latest\"" "$tmp"
grep -Fxq "  sha256 \"$actual\"" "$tmp"
chmod 644 "$tmp"
mv "$tmp" "$cask"
echo "Exner を $current から $latest に更新しました。"
