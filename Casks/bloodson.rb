# frozen_string_literal: true

# Kept at the latest release by .github/workflows/release.yml.
cask "bloodson" do
  version "0.1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/roderik/bloodson/releases/download/v#{version}/Bloodson-#{version}-macos-arm64.zip"
  name "Bloodson"
  desc "Desktop controller for Sonos speakers"
  homepage "https://github.com/roderik/bloodson"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on arch: :arm64
  depends_on macos: ">= :sequoia"

  app "Bloodson.app"
  binary "#{appdir}/Bloodson.app/Contents/MacOS/Bloodson", target: "bloodson"

  zap trash: [
    "~/Library/Application Support/Bloodson",
    "~/Library/Caches/Bloodson",
  ]

  caveats <<~EOS
    Bloodson is signed with the project's own certificate and not notarized by Apple.
    macOS blocks the first start: allow it in System Settings, Privacy & Security.
  EOS
end
