# frozen_string_literal: true

# Kept at the latest release by .github/workflows/release.yml.
cask "bloodson" do
  version "0.1.0"
  sha256 "7aed35d94de30d20cffc2b8ca2b06ae5d9c85572ce72d7dd138338ea62b1cb40"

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
