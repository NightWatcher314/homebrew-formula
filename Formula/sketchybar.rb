class Sketchybar < Formula
  desc "SketchyBar CLI and status bar with a SwiftUI frontend"
  homepage "https://github.com/NightWatcher314/homebrew-formula"
  url "https://github.com/NightWatcher314/homebrew-formula/releases/download/sketchybar-v0.1.0/SketchyBar-0.1.0.zip"
  version "0.1.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  env :std
  depends_on arch: :arm64
  depends_on macos: :tahoe

  # GPL-3.0-only applies to the upstream engine.
  resource "engine" do
    url "https://github.com/FelixKratz/SketchyBar/archive/refs/tags/v2.24.1.tar.gz"
    sha256 "802c689799ecec741f5bff1926c37f247fd6ad23524edfbccc9a0f817fd7238a"
  end

  def install
    resource("engine").stage do
      ENV.delete("CFLAGS")
      ENV.delete("LDFLAGS")
      ENV.delete("CXXFLAGS")
      system "make"
      system "codesign", "--force", "-s", "-", "bin/sketchybar"
      bin.install "bin/sketchybar"
    end

    # Homebrew enters the bundle if it is the only entry in the ZIP.
    if buildpath.basename.to_s == "SketchyBar.app"
      libexec.mkpath
      cp_r buildpath, libexec
    else
      libexec.install "SketchyBar.app"
    end

    (libexec/"start").write <<~SH
      #!/bin/bash
      cleanup() {
        trap '' TERM INT HUP
        jobs -pr | while read -r pid; do kill "$pid" 2>/dev/null; done
        wait
      }
      trap cleanup EXIT
      trap 'exit 0' TERM INT HUP

      "#{opt_bin}/sketchybar" &
      engine=$!
      "#{opt_libexec}/SketchyBar.app/Contents/MacOS/SketchyBar" &
      wait "$engine"
    SH
    chmod 0755, libexec/"start"
  end

  service do
    run opt_libexec/"start"
    environment_variables PATH: std_service_path_env
    keep_alive true
    process_type :interactive
  end

  test do
    system bin/"sketchybar", "-v"
    assert_path_exists libexec/"SketchyBar.app/Contents/MacOS/SketchyBar"
  end
end
