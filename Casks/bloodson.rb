# frozen_string_literal: true

# Kept at the latest release by .github/workflows/release.yml.
cask "bloodson" do
  version "0.2.1"
  sha256 "ea3df4ca6ce2cc7f19814ad88290117aac539de0d1af4a8713721af62d6f1636"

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
