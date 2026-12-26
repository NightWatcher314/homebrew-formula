class Sketchybar < Formula
  desc "SketchyBar CLI and status bar with a SwiftUI widget host"
  homepage "https://github.com/NightWatcher314/homebrew-formula"
  url "https://github.com/NightWatcher314/homebrew-formula/releases/download/sketchybar-v0.3.2/SketchyBar-0.3.2.zip"
  version "0.3.2"
  sha256 "2c2981e6aa6f4dc71223a47a5cbe7cdb0991200947328d80afa0bbce7a14e82f"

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

    libexec.install "SketchyBar.app"

    (libexec/"start").write <<~SH
      #!/bin/bash
      cleanup() {
        trap '' TERM INT HUP
        for pid in $(jobs -p); do kill "$pid" 2>/dev/null; done
        wait
      }
      supervise_frontend() {
        trap cleanup EXIT
        trap 'exit 0' TERM INT HUP
        while true; do
          "#{opt_libexec}/SketchyBar.app/Contents/MacOS/SketchyBar" &
          wait "$!"
          # Rate-limit every restart, including clean exits and crashes.
          sleep 5 &
          wait "$!"
        done
      }

      trap cleanup EXIT
      trap 'exit 0' TERM INT HUP

      "#{opt_bin}/sketchybar" &
      engine=$!
      supervise_frontend &
      wait "$engine"
    SH
    chmod 0755, libexec/"start"
  end

  service do
    run opt_libexec/"start"
    environment_variables PATH: std_service_path_env, LANG: "en_US.UTF-8", SKETCHYBAR_NATIVE: "1"
    keep_alive true
    process_type :interactive
  end

  test do
    system "/bin/bash", "-n", libexec/"start"
    system libexec/"SketchyBar.app/Contents/MacOS/SketchyBar", "--check"
    system bin/"sketchybar", "-v"
    assert_path_exists libexec/"SketchyBar.app/Contents/MacOS/SketchyBar"
  end
end
