#!/bin/bash
set -e -o pipefail

cask=haru-256/tap/mozkey
latest=$(brew livecheck --cask --json "$cask" |
    jq -er '.[0].version | select(.latest != null) | if .outdated then .latest else "" end')

if [ -n "$latest" ]; then
    brew bump-cask-pr --write-only --version="$latest" "$cask"
else
    echo 'MozkeyのCaskに更新はありません。'
fi
