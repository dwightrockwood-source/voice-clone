<div align="center">

<img src="assets/icon.png" alt="Voice Clone app icon" width="128" height="128">

# Voice Clone

**A free, local AI voice cloning app for Apple Silicon Macs — type anything and hear it spoken in your own cloned voice, 100% on your Mac.**

[![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-MLX-555555?logo=apple&logoColor=white)](#installation)
[![Swift 5](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)](https://developer.apple.com/xcode/swiftui/)
[![Python 3.11+](https://img.shields.io/badge/Python-3.11%2B-3776AB?logo=python&logoColor=white)](https://www.python.org)
[![F5-TTS](https://img.shields.io/badge/Model-F5--TTS-8A2BE2)](https://github.com/SWivid/F5-TTS)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![GitHub Stars](https://img.shields.io/github/stars/dwightrockwood-source/voice-clone?style=social)](https://github.com/dwightrockwood-source/voice-clone/stargazers)

### [⬇️ Get Voice Clone](#installation)

<img src="assets/preview.png" alt="The Voice Clone app window with a text box, Normal/Excited and Fast/Best options, a Say It button, and a list of saved clips" width="100%">

</div>

---

## Why Voice Clone?

Most voice cloning tools want you to upload your voice to someone else's servers, make an account, or pay per minute. Voice Clone does it all on your own Mac instead.

- 🔒 **Private by design** — your voice sample and every generated clip stay on your Mac; after the one-time model download it works fully offline
- 🆓 **Free & open source** — no accounts, no subscriptions, no API keys, MIT licensed
- 🍎 **Built for Apple Silicon** — uses [F5-TTS](https://github.com/SWivid/F5-TTS) through Apple's [MLX](https://github.com/ml-explore/mlx) framework, so it runs fast on the M-series chip
- 🖥️ **Simple native app** — a clean SwiftUI window: type, click **Say It**, listen
- ⌨️ **Or use the terminal** — a small Python script and a double-clickable launcher for quick jobs

## ✨ Feature Highlights

| | Feature | What it does |
|---|---|---|
| 🎙️ | **Clone From a Short Clip** | Give it an 8–12 second recording of a voice plus the exact words spoken, and it reads any new text in that voice. |
| 🎭 | **Two Voice Styles** | Keep a **Normal** and an **Excited** reference clip and switch between them with a segmented control. |
| ⚡ | **Fast or Best** | **Fast** (≈ 10 s per line) for quick drafts, **Best** (≈ 20 s per line) for the cleanest result. |
| 🎲 | **Seed Control** | Turn on **Seed** to get repeatable takes, or change the number to hear a different take of the same sentence. |
| 📜 | **Long Text Splitting** | Longer paragraphs are split into sentence-sized pieces, generated one by one with short natural pauses, then joined and level-normalized. |
| 📈 | **Live Progress** | The status bar shows what's happening ("Making your voice… part 2 of 4"), a timer, and how long the last clip took. |
| 🗂️ | **Clip Library** | Every clip is saved as a `.wav` automatically. Play/stop, show in Finder, or move to Trash right from the list. |
| 🔁 | **Always-Ready Engine** | The app keeps the model loaded in a background Python process, so you don't wait for it to reload on every clip. |
| ⌨️ | **Command Line & Launcher** | `say.py "text" -o out.wav` for scripts, or double-click **Say It.command** for a simple dialog prompt. |

## 📦 Installation

Requires an Apple Silicon Mac (M1 or newer) running macOS 14+, Python 3.11+, and the Xcode Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/dwightrockwood-source/voice-clone.git
cd voice-clone
./install.sh
```

`install.sh` will:

1. Create a Python environment in `~/Library/Application Support/VoiceClone/venv`
2. Install `f5-tts-mlx` and download the F5-TTS model once (a few hundred MB)
3. Copy the backend into `~/Library/Application Support/VoiceClone/`
4. Build **Voice Clone.app** and put it in `/Applications`

> **First launch note:** the app is ad-hoc signed (not with an Apple Developer ID). If macOS says it can't verify the app, **right-click Voice Clone → Open**, then click **Open** again. You only need to do this once.

### Add your voice

The repo ships with **no voice recordings**. Add your own:

| File | What goes there |
|---|---|
| `~/Library/Application Support/VoiceClone/voices/normal.wav` | An 8–12 s clip of your voice, clear and without background noise (24 kHz mono WAV works best) |
| `~/Library/Application Support/VoiceClone/voices/normal.txt` | The exact words spoken in `normal.wav` |
| `voices/excited.wav` + `voices/excited.txt` | *(optional)* A second, more energetic clip for the **Excited** style |
| `ref_clip_24k.wav` + `ref_text.txt` | *(only for `say.py` / Say It.command)* The clip and transcript used by the command-line tool |

Tip: convert any recording with `ffmpeg -i my-voice.m4a -ac 1 -ar 24000 voices/normal.wav`.

#### Example script to read

Not sure what to say? Read this aloud at a natural pace (about 10–15 seconds), then copy the same text into your transcript file (`voices/normal.txt`, or `ref_text.txt` for the command-line tool). The transcript must match the words in your recording exactly.

```text
I pour a fresh cup of coffee and watch the steam rise. Outside, the sky looks bright, with a cool breeze in the trees. Then I grab my jacket and take a quick walk around the block.
```

You can also find it in [`voices/example-script.txt.example`](voices/example-script.txt.example).

## 🚀 Usage

### The app

1. Open **Voice Clone** from Launchpad or Spotlight and wait for "Ready".
2. Type what you want it to say.
3. Pick **Normal** / **Excited** and **Fast** / **Best**, optionally set a **Seed**.
4. Click **Say It** (or press **⌘↩**). The clip plays automatically and appears in **Your clips**.

### Terminal

```bash
cd ~/Library/Application\ Support/VoiceClone
source venv/bin/activate
python say.py "Hello! This is a sample sentence." -o hello.wav
```

Options: `--speed 0.9` (slower), `--seed 7` (different take), `--steps 16` (a bit better, slower).

Or double-click **Say It.command** in that folder, type your text in the dialog, and it plays the result.

## 🛡️ Responsible Use & Privacy

Voice cloning can be misused. Please use it responsibly:

- ✅ Only clone **your own voice**, or a voice whose owner has clearly agreed.
- ❌ Don't use it to impersonate anyone, scam people, or make it sound like someone said something they didn't.
- 🏷️ Consider labeling AI-generated audio when you share it.

**Everything stays on your Mac.** Voice Clone has no analytics, no tracking, and no accounts. Your voice samples and generated clips live only in `~/Library/Application Support/VoiceClone/`. The only network access is the one-time download of the open [F5-TTS MLX model](https://huggingface.co/lucasnewman/f5-tts-mlx) during install; after that it runs offline.

## 🗂️ Project Layout

```
voice-clone/
├── app/                  Native macOS app
│   ├── src/VoiceClone.swift  SwiftUI window, clip library, engine connection
│   ├── src/icon.swift        Draws the app icon
│   ├── Info.plist
│   └── build.sh              Builds Voice Clone.app
├── say.py                Command-line generator
├── voice_server.py       Background engine used by the app (JSON over stdin/stdout)
├── Say It.command        Double-click launcher with a dialog prompt
├── install.sh            One-step setup
├── requirements.txt      Python dependencies
├── voices/               Put your own reference clips here (none included)
└── assets/               Icon and preview images
```

## 🙏 Credits

- [F5-TTS](https://github.com/SWivid/F5-TTS) by the F5-TTS team
- [f5-tts-mlx](https://github.com/lucasnewman/f5-tts-mlx) by Lucas Newman, which brings F5-TTS to Apple Silicon

## 🤝 Contributing

Bug reports, ideas, and pull requests are welcome! See [CONTRIBUTING.md](CONTRIBUTING.md). If Voice Clone is useful to you, a ⭐ helps other people find it.

## 📄 License

[MIT](LICENSE) © 2026 Dwight Rockwood

The F5-TTS model weights are downloaded separately and are covered by their own license.
