#!/bin/bash
set -euo pipefail

cask=Casks/mozkey.rb
repo=koyasi777/mozkey
current=$(sed -nE 's/^  version "([^"]+)"$/\1/p' "$cask")
latest=$(curl -fsSL --retry 3 "https://api.github.com/repos/$repo/releases/latest" |
    jq -er --arg current "$current" '
        def version:
            if test("\\A[0-9]+\\.[0-9]+\\.[0-9]+\\z") then split(".") | map(tonumber)
            else error("Invalid Mozkey version") end;
        .tag_name | select(startswith("v")) | ltrimstr("v") |
        if version > ($current | version) then . else "" end
    ')

if [[ -z "$latest" ]]; then
    echo 'MozkeyのCaskに更新はありません。'
    exit 0
fi

release="https://github.com/$repo/releases/download/v$latest"
pkg="Mozkey_v${latest}_macos_universal.pkg"
expected=$(curl -fsSL --retry 3 "$release/SHA256SUMS.txt" |
    awk -v pkg="$pkg" 'NF == 2 && $2 == pkg { print $1 }')
if [[ ! "$expected" =~ ^[0-9a-f]{64}$ ]]; then
    echo "$pkg の SHA-256 を特定できませんでした。" >&2
    exit 1
fi

actual=$(curl -fsSL "$release/$pkg" | shasum -a 256 | awk '{print $1}')
if [[ "$actual" != "$expected" ]]; then
    echo "$pkg の SHA-256 が一致しません。" >&2
    exit 1
fi

tmp=$(mktemp "$cask.XXXXXX")
trap 'rm -f "$tmp"' EXIT
sed -E -e "s/^  version \".*\"$/  version \"$latest\"/" \
       -e "s/^  sha256 \".*\"$/  sha256 \"$actual\"/" "$cask" > "$tmp"
grep -Fxq "  sha256 \"$actual\"" "$tmp"
chmod 644 "$tmp"
mv "$tmp" "$cask"
echo "Mozkey を $current から $latest に更新しました。"
