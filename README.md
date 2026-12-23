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
