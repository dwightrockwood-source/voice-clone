#!/bin/zsh
# Voice Clone installer for Apple Silicon Macs.
# Sets up a local Python environment with F5-TTS (MLX), downloads the model once,
# copies the backend into ~/Library/Application Support/VoiceClone, and builds + installs the app.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
DATA="$HOME/Library/Application Support/VoiceClone"
VENV="$DATA/venv"

if [[ "$(uname -m)" != "arm64" ]]; then
  echo "Voice Clone needs an Apple Silicon Mac (M1 or newer)."; exit 1
fi

PY=""
for c in python3.12 python3.11 python3; do
  if command -v "$c" >/dev/null 2>&1; then PY="$c"; break; fi
done
if [[ -z "$PY" ]]; then
  echo "Python 3.11 or newer is required. Install it with:  brew install python@3.11"; exit 1
fi

echo "==> Setting up Voice Clone in: $DATA"
mkdir -p "$DATA/voices" "$DATA/outputs"
cp "$SRC/say.py" "$SRC/voice_server.py" "$SRC/Say It.command" "$DATA/"
chmod +x "$DATA/Say It.command" "$DATA/say.py"

echo "==> Creating Python environment"
[[ -x "$VENV/bin/python" ]] || "$PY" -m venv "$VENV"
"$VENV/bin/python" -m pip install --upgrade pip >/dev/null
"$VENV/bin/python" -m pip install -r "$SRC/requirements.txt"

echo "==> Downloading the F5-TTS model (one time, a few hundred MB)"
"$VENV/bin/python" -c 'from f5_tts_mlx.cfm import F5TTS; F5TTS.from_pretrained("lucasnewman/f5-tts-mlx"); print("Model ready.")'

echo "==> Building the Voice Clone app"
"$SRC/app/build.sh" --install

cat <<EOF

Done! Next:
  1. Add your voice: put an 8-12 second clip of your own voice at
       $DATA/voices/normal.wav   (24 kHz mono WAV works best)
     and write the exact words spoken in that clip in
       $DATA/voices/normal.txt
  2. Optional second style: voices/excited.wav + voices/excited.txt
     (without it, pick "Normal" in the app)
  3. For the command-line tool, also add:
       $DATA/ref_clip_24k.wav + $DATA/ref_text.txt
  4. Open "Voice Clone" from Launchpad or Spotlight.
EOF
