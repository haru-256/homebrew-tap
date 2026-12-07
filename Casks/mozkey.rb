cask "mozkey" do
  version "1.2.0"
  sha256 "6983a9f813f00e434ef6a1f54147fdecf87ee11a85ca2b39bf31a7e613b5f384"

  url "https://github.com/koyasi777/mozkey/releases/download/v#{version}/Mozkey_v#{version}_macos_universal.pkg"
  name "Mozkey"
  desc "Japanese input method with contextual conversion"
  homepage "https://github.com/koyasi777/mozkey"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :monterey

  pkg "Mozkey_v#{version}_macos_universal.pkg"

  uninstall pkgutil: /^org\.mozc\.pkg\.JapaneseInput$/

  caveats <<~EOS
    Log out and back in, then add Hiragana (Mozkey) in System Settings
    under Keyboard > Text Input > Edit.
  EOS
end
