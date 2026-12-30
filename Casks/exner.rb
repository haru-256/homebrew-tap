cask "exner" do
  version "1.5.1"
  sha256 "97e4f739e091a023f26b0b7186f8ff36e97f12ca36a10e26519d19f8542ca3c1"

  url "https://exner.jp/download/#{version}/exner-ime-#{version}-macos-arm64.dmg"
  name "Exner IME"
  desc "Japanese input method"
  homepage "https://exner.jp/"

  depends_on arch: :arm64, macos: :ventura

  pkg "Exner 日本語入力 インストーラー.app/Contents/Resources/exner-ime-#{version}-macos-arm64.pkg"

  uninstall pkgutil: "jp.exner.inputmethod.ExnerIME.pkg"

  caveats <<~EOS
    システム設定の「キーボード → テキスト入力 → 編集」で「Exner IME」を追加する。
  EOS
end
