#!/bin/sh
set -u
cd "$(dirname "$0")"
mkdir -p dist
rm -f dist/dafeiyu-tts-1.0.0.bfpack
if command -v zip >/dev/null 2>&1; then
    zip -q -r dist/dafeiyu-tts-1.0.0.bfpack manifest.json main.sh
    echo "ok dist/dafeiyu-tts-1.0.0.bfpack"
    exit 0
fi
if command -v python3 >/dev/null 2>&1; then
    python3 - <<'PYEOF'
import zipfile
with zipfile.ZipFile("dist/dafeiyu-tts-1.0.0.bfpack", "w", zipfile.ZIP_DEFLATED) as z:
    z.write("manifest.json")
    z.write("main.sh")
print("ok dist/dafeiyu-tts-1.0.0.bfpack")
PYEOF
    exit 0
fi
echo "需要 zip 或 python3 才能打包"
exit 1
