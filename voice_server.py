#!/usr/bin/env python3
"""Persistent voice server for the Voice Clone app.
Reads one JSON request per line on stdin, writes JSON events per line on stdout.
Request: {"id": "...", "text": "...", "voice": "normal", "seed": null, "steps": 8, "speed": 1.0, "output": optional path}
Events: ready | started | chunk | done | error
"""
import os, sys, json, re, time, datetime, traceback
HERE = os.path.dirname(os.path.abspath(__file__))
_proto = os.fdopen(os.dup(1), "w", buffering=1)
os.dup2(2, 1)  # library noise -> stderr
sys.stdout = sys.stderr

def emit(**k):
    _proto.write(json.dumps(k) + "\n"); _proto.flush()

import numpy as np, soundfile as sf, mlx.core as mx
from f5_tts_mlx.cfm import F5TTS
from f5_tts_mlx.utils import convert_char_to_pinyin
SR, HOP, TARGET_RMS = 24000, 256, 0.1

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

_voices = {}
def voice(name):
    if name not in _voices:
        d = os.path.join(HERE, "voices")
        a, _ = sf.read(os.path.join(d, name + ".wav"))
        a = mx.array(a.astype(np.float32))
        rms = mx.sqrt(mx.mean(mx.square(a)))
        if rms < TARGET_RMS: a = a * TARGET_RMS / rms
        _voices[name] = (a, open(os.path.join(d, name + ".txt")).read().strip())
    return _voices[name]

def synth(model, text, vname="normal", seed=None, steps=8, speed=1.0, method="rk4", on_chunk=None):
    text = " ".join(text.split())
    if text and text[-1] not in ".!?": text += "."
    audio, ref_text = voice(vname)
    ref_frames = audio.shape[0] // HOP
    ref_len = len(ref_text.encode("utf-8"))
    cs = chunks(text); pieces = []
    for i, c in enumerate(cs, 1):
        if on_chunk: on_chunk(i, len(cs))
        dur = ref_frames + int(ref_frames / ref_len * len(c.encode("utf-8")) / speed)
        wave, _ = model.sample(mx.expand_dims(audio, 0), text=convert_char_to_pinyin([ref_text + " " + c]),
                               duration=dur, steps=steps, method=method, speed=speed,
                               cfg_strength=2.0, sway_sampling_coef=-1.0, seed=seed)
        wave = wave[audio.shape[0]:]; mx.eval(wave)
        pieces.append(np.array(wave)); pieces.append(np.zeros(int(0.2 * SR), dtype=np.float32))
    wav = np.concatenate(pieces)
    peak = float(np.max(np.abs(wav))) or 1.0
    if peak > 0.95: wav = wav * 0.95 / peak
    return wav

def main():
    t0 = time.time()
    model = F5TTS.from_pretrained("lucasnewman/f5-tts-mlx")
    emit(type="ready", load_seconds=round(time.time() - t0, 1),
         voices=sorted(f[:-4] for f in os.listdir(os.path.join(HERE, "voices")) if f.endswith(".wav")))
    for line in sys.stdin:
        line = line.strip()
        if not line: continue
        rid = None
        try:
            req = json.loads(line); rid = req.get("id")
            if req.get("cmd") == "ping": emit(type="pong", id=rid); continue
            t = time.time(); emit(type="started", id=rid)
            wav = synth(model, req["text"], req.get("voice", "normal"), req.get("seed"),
                        int(req.get("steps", 8)), float(req.get("speed", 1.0)), req.get("method", "rk4"),
                        lambda i, n: emit(type="chunk", id=rid, index=i, total=n))
            out = req.get("output") or os.path.join(HERE, "outputs",
                    datetime.datetime.now().strftime("clip_%Y-%m-%d_%H-%M-%S.wav"))
            os.makedirs(os.path.dirname(out), exist_ok=True)
            sf.write(out, wav, SR)
            emit(type="done", id=rid, path=out, audio_seconds=round(len(wav) / SR, 2), took=round(time.time() - t, 1))
        except Exception as e:
            traceback.print_exc()
            emit(type="error", id=rid, message=str(e))

if __name__ == "__main__":
    main()
