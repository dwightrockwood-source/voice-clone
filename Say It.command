#!/bin/zsh
# Double-click me: type something and hear it in your cloned voice.
cd "$(dirname "$0")"
export HF_HUB_OFFLINE=1
source "$HOME/Library/Application Support/VoiceClone/venv/bin/activate"
while true; do
  TEXT=$(osascript -e 'try' -e 'text returned of (display dialog "What should your AI voice say?" default answer "" buttons {"Quit", "Say It"} default button "Say It" cancel button "Quit" with title "Say It")' -e 'on error' -e 'return ""' -e 'end try')
  [[ -z "$TEXT" ]] && { echo "Bye!"; exit 0; }
  echo "Making audio... (about 20-30 seconds per sentence)"
  OUT=$(python say.py "$TEXT" 2>/dev/null | tail -1)
  if [[ -f "$OUT" ]]; then
    echo "Saved: $OUT"
    afplay "$OUT"
  else
    echo "Something went wrong."; python say.py "$TEXT"
  fi
done
