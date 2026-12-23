"""Draws effects so they can be judged by eye: the wave above, the spectrogram below, and prints how loud
each is. Run: python tools/audio/look.py out.png name [name ...]   (needs numpy, Pillow and ffmpeg)"""
import os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw

SR = 44100
SFX = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "game/assets/audio/sfx")
W, H1, H2 = 640, 70, 190
rows = []
for name in sys.argv[2:]:
    path = os.path.join(SFX, name + ".ogg")
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype(float)
    small = re.findall(r"I:\s+(-?[\d.]+) LUFS", subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "highpass=f=220,highpass=f=220,apad=pad_dur=1,ebur128=framelog=quiet", "-f", "null", "-"], capture_output=True, text=True).stderr)[-1]
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "apad=pad_dur=1,ebur128=framelog=quiet:peak=sample", "-f", "null", "-"], capture_output=True, text=True).stderr
    lufs = re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1]
    win = SR // 20
    rms = np.sqrt(np.convolve(x ** 2, np.ones(win) / win, "same"))
    jump = np.abs(np.diff(x)).max()
    print("%-15s %5.2fs  %6s LUFS (%6s on a laptop speaker)  loudest 50ms %6.1f dB  peak %5.1f dB  over %d  biggest step %.2f  ends %.4f %.4f  dc %.4f" % (name, len(x) / SR, lufs, small, 20 * np.log10(rms.max() + 1e-9), 20 * np.log10(np.abs(x).max()), (np.abs(x) >= 0.999).sum(), jump, x[0], x[-1], x.mean()))
    im = Image.new("RGB", (W, H1 + H2), (18, 14, 12)); dr = ImageDraw.Draw(im)
    seg = np.array_split(x, W)
    for i, s in enumerate(seg): dr.line([(i, H1 / 2 - s.max() * H1 / 2), (i, H1 / 2 - s.min() * H1 / 2)], fill=(234, 189, 69))
    n = 2048; hop = max(1, (len(x)) // W); y = np.pad(x, n // 2)
    fr = np.stack([y[i * hop:i * hop + n] * np.hanning(n) for i in range(W)])
    S = 20 * np.log10(np.abs(np.fft.rfft(fr, axis=1)) / n * 4 + 1e-7)
    f = np.geomspace(30, 16000, H2)[::-1]
    S = S[:, np.clip((f / SR * n).round().astype(int), 1, n // 2)].T
    k = np.clip((S + 85) / 75, 0, 1)
    im.paste(Image.fromarray((np.stack([k ** 0.7, k ** 1.4 * 0.85, np.where(k < .4, k * 1.2, .48 - (k - .4) * .5)], -1) * 255).clip(0, 255).astype("uint8")), (0, H1))
    for hz in (100, 1000, 5000):
        yy = H1 + int(np.argmin(np.abs(f - hz))); dr.line([(0, yy), (6, yy)], fill=(255, 255, 255)); dr.text((8, yy - 5), str(hz), fill=(200, 200, 200))
    for s in range(1, int(len(x) / SR) + 1): dr.line([(s * SR / len(x) * W, H1 + H2 - 5), (s * SR / len(x) * W, H1 + H2)], fill=(255, 255, 255))
    dr.text((W - 110, 3), name, fill=(246, 234, 208)); rows.append(im)
cols = 2 if len(rows) > 1 else 1
sheet = Image.new("RGB", (W * cols + 6, (H1 + H2 + 6) * ((len(rows) + cols - 1) // cols)))
for i, im in enumerate(rows): sheet.paste(im, ((i % cols) * (W + 6), (i // cols) * (H1 + H2 + 6)))
sheet.save(sys.argv[1])
