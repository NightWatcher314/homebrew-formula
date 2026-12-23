cask "sketchybar" do
  version "0.1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/NightWatcher314/homebrew-formula/releases/download/sketchybar-v#{version}/SketchyBar-#{version}.zip"
  name "SketchyBar"
  desc "SwiftUI frontend for SketchyBar and yabai"
  homepage "https://github.com/NightWatcher314/homebrew-formula"

  depends_on macos: :tahoe
  depends_on arch: :arm64

  app "SketchyBar.app"
end
