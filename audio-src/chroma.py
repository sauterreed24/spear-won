import sys, numpy as np
from scipy.io import wavfile
import subprocess
name, bpm, beats, prog = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), sys.argv[4].split(',')
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'/home/claude/tactics/music/{name}.mp3', '-ac', '1', '-ar', '22050', '/tmp/smp/c.wav'], check=True)
sr, x = wavfile.read('/tmp/smp/c.wav'); x = x.astype(np.float32)
bar = 60 / bpm * beats; nb = int(len(x) / sr / bar); PCN = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B']
out = []
for b in range(nb):
    seg = x[int(b * bar * sr):int((b + 1) * bar * sr)]; F = np.abs(np.fft.rfft(seg * np.hanning(len(seg)))); f = np.fft.rfftfreq(len(seg), 1 / sr)
    m = (f > 60) & (f < 2000); mid = np.round(69 + 12 * np.log2(f[m] / 440)).astype(int) % 12; ch = np.bincount(mid, weights=F[m] ** 2, minlength=12); ch /= ch.max()
    top = [PCN[i] for i in np.argsort(ch)[::-1][:4]]; out.append(f'{b + 1}:{prog[b % len(prog)]}:{"".join(t.ljust(3) for t in top)}')
print('\n'.join(' | '.join(out[i:i + 4]) for i in range(0, len(out), 4)))
