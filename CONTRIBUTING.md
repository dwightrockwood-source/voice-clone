# Contributing to Voice Clone

Thanks for wanting to help make Voice Clone better! 🎉

## Reporting bugs or suggesting features

- Open an [issue](https://github.com/dwightrockwood-source/voice-clone/issues) and describe what happened.
- Include your macOS version, your Mac model, and steps to reproduce if it's a bug.
- Screenshots help a lot.

## Pull requests

1. Fork the repo and create a branch for your change.
2. Install and test locally:
   ```bash
   ./install.sh
   open "/Applications/Voice Clone.app"
   ```
3. Keep the existing look and feel, and keep changes focused.
4. **Never commit audio files**, voice samples, generated clips, transcripts of personal recordings, secrets, or personal paths. Use generic sample text in screenshots.
5. Open a pull request with a short description of what changed and why.

## Responsible use

Please keep contributions in line with the responsible-use notes in the [README](README.md#-responsible-use--privacy): Voice Clone is meant for cloning your own voice, or a voice whose owner agreed.

## Code style

- App: Swift 5 + SwiftUI/AppKit, targeting macOS 14 on Apple Silicon.
- Engine: Python 3.11+ with `f5-tts-mlx`.
- Prefer simple, readable code and native macOS controls.

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
