# voices/

Put your own reference clips here. **No recordings are included in this repo.**

| File | What goes there |
|---|---|
| `normal.wav` | An 8–12 second clip of your voice (24 kHz mono WAV works best) |
| `normal.txt` | The exact words spoken in `normal.wav` |
| `excited.wav` | *(optional)* A second, more energetic clip for the **Excited** style |
| `excited.txt` | *(optional)* The exact words spoken in `excited.wav` |

After installing, these live in `~/Library/Application Support/VoiceClone/voices/`.

Convert a recording with:

```bash
ffmpeg -i my-voice.m4a -ac 1 -ar 24000 normal.wav
```

Only use your own voice, or a voice whose owner has agreed.
