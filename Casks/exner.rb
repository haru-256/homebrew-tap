cask "exner" do
  version "1.4.0"
  sha256 "ffe3bf78c5b4ae827f23bc4888554de2a8aa59441f7f59d67b919d7b98c9fb8c"

  url "https://exner.jp/download/#{version}/exner-ime-#{version}-macos-arm64.dmg"
  name "Exner IME"
  desc "Japanese input method"
  homepage "https://exner.jp/"

  depends_on arch: :arm64, macos: :ventura

  pkg "Exner IME インストーラー.app/Contents/Resources/exner-ime-#{version}-macos-arm64.pkg"

  uninstall pkgutil: "jp.exner.inputmethod.ExnerIME.pkg"

  caveats <<~EOS
    システム設定の「キーボード → テキスト入力 → 編集」で「Exner IME」を追加する。
  EOS
end
