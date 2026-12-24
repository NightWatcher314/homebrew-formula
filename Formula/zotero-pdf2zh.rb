class ZoteroPdf2zh < Formula
  desc "Zotero PDF → ZH local server"
  homepage "https://github.com/guaguastandup/zotero-pdf2zh"
  url "https://github.com/guaguastandup/zotero-pdf2zh/releases/download/v4.3.6/server.zip"
  sha256 "214be19874e3ce8ddefc16f1a8743e49c96ba5bf941099d937379be2e069d3b7"
  license "AGPL-3.0-or-later"
  revision 1

  depends_on "uv" => :build
  depends_on "python@3.12"
  depends_on "spatialindex"

  preserve_rpath

  def install
    libexec.install Dir["*"]

    ENV["UV_NO_CONFIG"] = "1"
    system "uv", "venv", libexec/"venv", "--python", formula_opt_bin("python@3.12")/"python3.12"
    system "uv", "pip", "install",
           "--python", libexec/"venv/bin/python",
           "flask",
           "toml",
           "pypdf",
           "argparse",
           "PyMuPDF",
           "packaging",
           "pdf2zh_next"

    (bin/"zotero-pdf2zh").write <<~SH
      #!/usr/bin/env bash
      set -euo pipefail

      ROOT="#{opt_libexec}"
      DATA="${ZOTERO_PDF2ZH_DATA:-#{var}/zotero-pdf2zh}"
      APP="$DATA/app"
      SRC_CFG="$ROOT/config"
      DST_CFG="$DATA/config"
      PYTHON="#{opt_libexec}/venv/bin/python"

      export LD_LIBRARY_PATH="#{formula_opt_lib("spatialindex")}:${LD_LIBRARY_PATH:-}"

      mkdir -p "$APP" "$DST_CFG" "$DATA/translated"

      for item in bo.mp3 favicon.svg index.html server.py requirements.txt utils warmup doc; do
        if [ -e "$ROOT/$item" ]; then
          rm -rf "$APP/$item"
          cp -R "$ROOT/$item" "$APP/$item"
        fi
      done

      rm -f "$APP"/README-*.pdf
      for readme in "$ROOT"/README-*.pdf; do
        [ -f "$readme" ] || continue
        item="$(basename "$readme")"
        cp "$readme" "$APP/$item"
      done

      if [ -d "$SRC_CFG" ]; then
        for f in "$SRC_CFG"/*.example; do
          [ -f "$f" ] || continue
          base="$(basename "$f")"
          if [ ! -f "$DST_CFG/$base" ]; then
            cp "$f" "$DST_CFG/$base"
          fi
        done
      fi

      rm -rf "$APP/config" "$APP/translated"
      ln -snf "$DST_CFG" "$APP/config"
      ln -snf "$DATA/translated" "$APP/translated"

      cd "$APP"
      exec "$PYTHON" server.py --check_update false "$@"
    SH
    chmod 0755, bin/"zotero-pdf2zh"
  end

  def caveats
    <<~EOS
      The service listens on port 47700:
        brew services start #{name}
      Data and config are stored in:
        #{var}/zotero-pdf2zh
    EOS
  end

  service do
    run [opt_bin/"zotero-pdf2zh", "--port", "47700"]
    keep_alive true
    working_dir opt_libexec
    log_path var/"log/zotero-pdf2zh.log"
    error_log_path var/"log/zotero-pdf2zh.log"
  end

  test do
    ENV["ZOTERO_PDF2ZH_DATA"] = testpath/"data"

    system bin/"zotero-pdf2zh", "--help"

    # Load the native extensions that macOS kills on an invalid code signature.
    system libexec/"venv/bin/python", "-c", <<~PYTHON
      import pymupdf
      import jiter
      import lxml.etree
      import pdf2zh_next
      from cryptography.hazmat.bindings import _rust
    PYTHON
  end
end
