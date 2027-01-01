# frozen_string_literal: true

# Kept at the latest release by .github/workflows/release.yml.
cask "bloodson" do
  version "0.2.0"
  sha256 "3d0a55d0c0520f3816ad1070f0868389c8610bae7c3db44cfb3b2f2f42becd3a"

  url "https://github.com/roderik/bloodson/releases/download/v#{version}/Bloodson-#{version}-macos-arm64.zip"
  name "Bloodson"
  desc "Desktop controller for Sonos speakers"
  homepage "https://source.tanstack.com/@roderik/bloodson"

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
end
