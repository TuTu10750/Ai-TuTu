#!/usr/bin/env python3
"""XTTS v2 声音克隆：用 reference wav + prompt text 读任意文本。
用法: python3 xtts_say.py --ref ref.wav --text "要读的话" --out out.wav [--lang zh-cn] [--chunk 60]
"""
import argparse, os, sys, wave

def split_chunks(text, limit):
    out, cur = [], ""
    for ch in "\n。？！；":
        pass
    # 按句号/问号/感叹号/分号切，再按长度合并
    import re
    sents = [s for s in re.split(r'(?<=[。？！；\n])', text) if s.strip()]
    for s in sents:
        if len(cur) + len(s) <= limit:
            cur += s
        else:
            if cur: out.append(cur)
            if len(s) > limit:
                # 单句过长，按逗号硬切
                while len(s) > limit:
                    cut = max(s.rfind(c, 0, limit) for c in "，,、")
                    cut = cut + 1 if cut > limit // 2 else limit
                    out.append(s[:cut]); s = s[cut:]
            cur = s
    if cur: out.append(cur)
    return out or [text]

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", required=True)
    ap.add_argument("--text", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--lang", default="zh-cn")
    ap.add_argument("--chunk", type=int, default=60)
    a = ap.parse_args()

    os.environ.setdefault("COQUI_TOS_AGREED", "1")
    os.environ.setdefault("TTS_HOME", "/root/tts_home")
    import numpy as np
    import soundfile as sf
    from TTS.api import TTS

    print("loading model...", flush=True)
    tts = TTS("tts_models/multilingual/multi-dataset/xtts_v2").to("cpu")
    chunks = split_chunks(a.text, a.chunk)
    print("chunks=%d" % len(chunks), flush=True)
    parts = []
    for i, c in enumerate(chunks):
        print("  synth %d/%d (%d chars)" % (i + 1, len(chunks), len(c)), flush=True)
        w = tts.tts(text=c, speaker_wav=a.ref, language=a.lang, split_sentences=False)
        parts.append(np.asarray(w, dtype=np.float32))
    audio = np.concatenate(parts) if parts else np.zeros(1, np.float32)
    sr = tts.synthesizer.output_sample_rate
    # 字节级淡入淡出防爆音（每块边界前后 20ms），这里只在整体首尾做，块内接缝用拼接补偿
    fade = int(sr * 0.02)
    if len(audio) > 2 * fade:
        audio[:fade] *= np.linspace(0, 1, fade, dtype=np.float32)
        audio[-fade:] *= np.linspace(1, 0, fade, dtype=np.float32)
    odir = os.path.dirname(os.path.abspath(a.out))
    if odir:
        os.makedirs(odir, exist_ok=True)
    sf.write(a.out, audio, sr, subtype="PCM_16")
    dur = len(audio) / sr
    print("saved: %s  sr=%d dur=%.2fs size=%d" % (a.out, sr, dur, os.path.getsize(a.out)))

if __name__ == "__main__":
    main()