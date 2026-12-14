"""Reads every video in a folder: what the voice says (faster-whisper) and the words on screen once a second
(tesseract). Writes <name>-speech.txt and <name>-screen.txt, and HITS.txt with every line that names a number
of issues, plus the still frames of those hits, to the output folder.
Usage: python3 check.py <videos folder> <output folder>"""
import os, re, subprocess, sys, glob, shutil
import numpy as np
from faster_whisper import WhisperModel

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
model = WhisperModel("small.en", device="cpu", compute_type="int8")
pat = re.compile(r"\b1\s?3\s?3\b|\d[\d,]*\s+(issues|editions)|(hundred|thirty)[- ]\w*\s+issues", re.I)
hits = []
for f in sorted(glob.glob(os.path.join(src, "*.mp4"))):
    name = os.path.basename(f)[:-4]
    pcm = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", "16000", "-f", "s16le", "-"], capture_output=True, check=True).stdout
    audio = np.frombuffer(pcm, np.int16).astype(np.float32) / 32768.0
    segs, _ = model.transcribe(audio, language="en", beam_size=5)
    speech = [f"{s.start:6.1f}  {s.text.strip()}" for s in segs]
    open(os.path.join(out, f"{name}-speech.txt"), "w").write("\n".join(speech) + "\n")
    hits += [f"{name} speech {l}" for l in speech if pat.search(l)]
    tmp = f"/tmp/frames-{name}"; shutil.rmtree(tmp, ignore_errors=True); os.makedirs(tmp)
    subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-vf", "fps=1,scale=1920:-1", f"{tmp}/%03d.png"], check=True)
    screen = []
    for p in sorted(glob.glob(f"{tmp}/*.png")):
        txt = subprocess.run(["tesseract", p, "-", "--psm", "11"], capture_output=True, text=True).stdout
        words = " ".join(txt.split())
        sec = int(os.path.basename(p)[:-4]) - 1
        screen.append(f"{sec:4d}s  {words}")
        if pat.search(words):
            hits.append(f"{name} screen {sec}s  {pat.search(words).group(0)}  | {words[:200]}")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-vf", "scale=960:-1", "-q:v", "4", os.path.join(out, f"hit-{name}-{sec:03d}.jpg")])
    open(os.path.join(out, f"{name}-screen.txt"), "w").write("\n".join(screen) + "\n")
    print(name, len(speech), "speech lines,", len(screen), "frames", flush=True)
open(os.path.join(out, "HITS.txt"), "w").write("\n".join(hits) + "\n")
print("\n".join(hits) or "no hits")
