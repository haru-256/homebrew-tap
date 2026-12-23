# homebrew-tap

[Mozkey](https://github.com/koyasi777/mozkey) をこのMacで管理するためのHomebrew Cask。

## インストール前の注意

- MozkeyとMozcは、インストール先の `/Library/Input Methods/Mozc.app` とPackage IDの `org.mozc.pkg.JapaneseInput` を共有する。同じMacでは共存できない。既存のMozcを残したい場合は、このCaskをインストールしない。
- Mozcに戻すときは、先に `brew uninstall --cask haru-256/tap/mozkey` を実行する。Mozcを入れ直してからこのCaskを削除すると、共通のPackage IDを通じてMozcのファイルも削除されるおそれがある。
- [Mozkey v1.4.0](https://github.com/koyasi777/mozkey/releases/tag/v1.4.0) のPKGは未署名・未公証。インストール前に対象バージョンの[リリースノート](https://github.com/koyasi777/mozkey/releases)で署名と公証の状況を確認する。インストールには管理者権限が必要。

## インストール

このMacでは、作業ツリーを `haru-256/tap` としてローカルに登録済み。

登録し直す場合は、このリポジトリのルートで次を実行する。

```sh
tap_path="$(brew --repository haru-256/tap)"
mkdir -p "$(dirname "$tap_path")"
ln -sh "$PWD" "$tap_path"
```

登録後はCask名を指定してインストールする。

```sh
brew install --cask haru-256/tap/mozkey
```

インストール後にログアウトして再ログインし、**システム設定 → キーボード → テキスト入力 → 編集**から「ひらがな（Mozkey）」を追加する。

登録済みのMacでBrewfileを使う場合は、次の行を追加する。

```ruby
cask "haru-256/tap/mozkey", trusted: true
```

## Cask の更新

GitHub Actions の [Update Mozkey](https://github.com/haru-256/homebrew-tap/actions/workflows/update-mozkey.yml) は毎日午前9時（日本時間）に最新の正式版を確認する。手動で実行する場合は **Run workflow** を選ぶ。

新版がある場合は macOS 版の PKG をダウンロードし、SHA-256 をリリース添付の `SHA256SUMS.txt` と照合する。一致した場合のみ `automation/update-mozkey` ブランチで更新 PR を作成する。すでに PR があれば同じ PR を更新する。

マージは手動で行う。配布元がリリースを撤回しても PR は自動で閉じないため、マージ前に PR 内のリンクから公開状況を確認する。

ローカルではリポジトリのルートで `make update-mozkey` を実行する。`brew` は不要。更新対象は `Casks/mozkey.rb` のみで、Mac にインストール済みの Mozkey は変更しない。
