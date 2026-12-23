#!/usr/bin/env python3
"""Local voice clone (F5-TTS on Apple Silicon via MLX). Usage: say.py "text" [-o out.wav]"""
import argparse, os, re, sys, time, datetime
import numpy as np, soundfile as sf, mlx.core as mx
from f5_tts_mlx.cfm import F5TTS
from f5_tts_mlx.utils import convert_char_to_pinyin

HERE = os.path.dirname(os.path.abspath(__file__))
SR, HOP = 24000, 256
FPS = SR / HOP
TARGET_RMS = 0.1

def chunks(text, max_chars=160):
    parts = [p.strip() for p in re.split(r"(?<=[.!?])\s+", text.strip()) if p.strip()]
    out, cur = [], ""
    for p in parts:
        if cur and len(cur) + len(p) + 1 > max_chars:
            out.append(cur); cur = p
        else:
            cur = (cur + " " + p).strip()
    if cur: out.append(cur)
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("text", nargs="?")
    ap.add_argument("-o", "--output")
    ap.add_argument("--speed", type=float, default=1.0)
    ap.add_argument("--steps", type=int, default=8)
    ap.add_argument("--seed", type=int, default=None)
    a = ap.parse_args()
    text = a.text if a.text else sys.stdin.read()
    text = " ".join(text.split())
    if not text: sys.exit("No text given.")
    if text[-1] not in ".!?": text += "."
    ref_audio_path = os.path.join(HERE, "ref_clip_24k.wav")
    ref_text = open(os.path.join(HERE, "ref_text.txt")).read().strip()
    out = a.output or os.path.join(HERE, "outputs", datetime.datetime.now().strftime("clip_%Y-%m-%d_%H-%M-%S.wav"))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)

    t0 = time.time()
    model = F5TTS.from_pretrained("lucasnewman/f5-tts-mlx")
    audio, sr = sf.read(ref_audio_path)
    audio = mx.array(audio.astype(np.float32))
    rms = mx.sqrt(mx.mean(mx.square(audio)))
    if rms < TARGET_RMS: audio = audio * TARGET_RMS / rms
    ref_frames = audio.shape[0] // HOP
    ref_len = len(ref_text.encode("utf-8"))
    pieces = []
    for i, c in enumerate(chunks(text), 1):
        print(f"[{i}] {c}", flush=True)
        dur = ref_frames + int(ref_frames / ref_len * len(c.encode("utf-8")) / a.speed)
        wave, _ = model.sample(mx.expand_dims(audio, 0), text=convert_char_to_pinyin([ref_text + " " + c]),
                               duration=dur, steps=a.steps, method="rk4", speed=a.speed,
                               cfg_strength=2.0, sway_sampling_coef=-1.0, seed=a.seed)
        wave = wave[audio.shape[0]:]
        mx.eval(wave)
        pieces.append(np.array(wave)); pieces.append(np.zeros(int(0.25 * SR), dtype=np.float32))
    wav = np.concatenate(pieces)
    peak = np.max(np.abs(wav)) or 1.0
    if peak > 0.95: wav = wav * 0.95 / peak
    sf.write(out, wav, SR)
    print(f"Saved {out} ({len(wav)/SR:.1f}s of audio, took {time.time()-t0:.1f}s)")
    print(out)

if __name__ == "__main__":
    main()
