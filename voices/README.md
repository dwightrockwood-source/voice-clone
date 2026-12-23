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

## Example script to read

Read this aloud at a natural pace (about 10–15 seconds) while recording your reference clip, then copy the same text into `normal.txt` (or `excited.txt` / `ref_text.txt`). The transcript must match the words in your recording exactly.

```text
I pour a fresh cup of coffee and watch the steam rise. Outside, the sky looks bright, with a cool breeze in the trees. Then I grab my jacket and take a quick walk around the block.
```

The same text is saved in [`example-script.txt.example`](example-script.txt.example).

Only use your own voice, or a voice whose owner has agreed.
