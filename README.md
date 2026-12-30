# homebrew-tap

日本語入力用の Homebrew Cask を管理する。

## [Exner IME](https://exner.jp/)

Apple Silicon 搭載の Mac（macOS 13 以降）で、dotfiles のルートから Exner だけを導入する場合は次を実行する。

```sh
mise bootstrap packages apply brew-cask:haru-256/tap/exner
```

公式 DMG 内の未署名の PKG（1.5.1）を管理者権限で実行し、`/Library/Input Methods/ExnerIME.app` にインストールする。システム設定の「キーボード → テキスト入力 → 編集」で「Exner IME」を追加する。

GitHub Actions の [Update Exner](https://github.com/haru-256/homebrew-tap/actions/workflows/update-exner.yml) は毎日午前9時（日本時間）に[公式の配布情報](https://exner.jp/download/latest.json)を確認する。手動実行も可能。

新版がある場合は macOS 版の DMG の SHA-256 を公式の値と照合し、読み取り専用でマウントする。PKG が一つだけあり、パスが想定の形式で、パッケージ ID とバージョンが一致した場合に限り、Cask のバージョン、SHA-256、PKG のパスを更新する。

変更があれば `automation/update-exner` ブランチで更新 PR を作成または更新する。マージは手動で行う。

ローカルで Cask を更新する場合は macOS で `make update-exner` を実行する。インストール済みの Exner は変更しない。

## [Mozkey](https://github.com/koyasi777/mozkey)

### インストール前の注意

- MozkeyとMozcは、インストール先の `/Library/Input Methods/Mozc.app` とPackage IDの `org.mozc.pkg.JapaneseInput` を共有する。同じMacでは共存できない。既存のMozcを残したい場合は、このCaskをインストールしない。
- Mozcに戻すときは、先に `brew uninstall --cask haru-256/tap/mozkey` を実行する。Mozcを入れ直してからこのCaskを削除すると、共通のPackage IDを通じてMozcのファイルも削除されるおそれがある。
- [Mozkey v1.4.0](https://github.com/koyasi777/mozkey/releases/tag/v1.4.0) のPKGは未署名・未公証。インストール前に対象バージョンの[リリースノート](https://github.com/koyasi777/mozkey/releases)で署名と公証の状況を確認する。インストールには管理者権限が必要。

### インストール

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

### Cask の更新

GitHub Actions の [Update Mozkey](https://github.com/haru-256/homebrew-tap/actions/workflows/update-mozkey.yml) は毎日午前9時（日本時間）に最新の正式版を確認する。手動で実行する場合は **Run workflow** を選ぶ。

新版がある場合は macOS 版の PKG をダウンロードし、SHA-256 をリリース添付の `SHA256SUMS.txt` と照合する。一致した場合のみ `automation/update-mozkey` ブランチで更新 PR を作成する。すでに PR があれば同じ PR を更新する。

マージは手動で行う。配布元がリリースを撤回しても PR は自動で閉じないため、マージ前に PR 内のリンクから公開状況を確認する。

ローカルではリポジトリのルートで `make update-mozkey` を実行する。`brew` は不要。更新対象は `Casks/mozkey.rb` のみで、Mac にインストール済みの Mozkey は変更しない。
