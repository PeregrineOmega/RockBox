#!/bin/sh
# Rebuild the browser emulator on macOS (Homebrew llvm + lld, Python venv at ~/.venvs/mpyre) and open it.
# History Of Sky's source samples (assets/mpyre-src) are not in the repo: the drum kit (assets/mpyre-src/extracted/
# sets_perc.json) and the cabinets (cabs.json, read by gen_mpyre_amp.py) are read back out of the published emulator,
# and so is the guitar/bass sound pack (docs/emu/index.html). Without them the kit is a silent placeholder.
#   tools/dev_emu_mac.sh
set -e
cd "$(dirname "$0")/.."
export PATH="$HOME/.venvs/mpyre/bin:/opt/homebrew/opt/llvm/bin:/opt/homebrew/opt/lld/bin:/opt/homebrew/bin:$PATH"
export DYLD_FALLBACK_LIBRARY_PATH=/opt/homebrew/lib
mkdir -p build/mpyre
python - <<'EOF'
import base64, json, re
from pathlib import Path
sets = Path("build/mpyre/sets.json")
kit = Path("assets/mpyre-src/extracted/sets_perc.json")   # the kit read back out of the published emulator
if kit.exists() and not Path("assets/mpyre-src/drums").exists():
    sets.write_text(kit.read_text())
elif not sets.exists():   # silent placeholder kit (the real one needs assets/mpyre-src)
    pcm = base64.b64encode(b"\0\0" * 64).decode()
    json.dump({"PERC": [dict(pcm=pcm, loop=None, deemph=0, root=60, lo=k, hi=k) for k in range(35, 52)]},
              sets.open("w"))
pack = Path("build/mpyre/soundpack.bin")
if not pack.exists():
    m = re.search(r'const PACK_B64 = "([^"]*)"', Path("docs/emu/index.html").read_text())
    if m and m.group(1):
        pack.write_bytes(base64.b64decode(m.group(1)))
EOF
python -c "import sys; sys.path.insert(0, 'tools'); import build; build.generate()" > build/gen.log 2>&1 \
    || { cat build/gen.log; exit 1; }
python tools/build_emu.py
[ "$1" = "--no-open" ] || open build/emu/m-pyre-emulator.html
