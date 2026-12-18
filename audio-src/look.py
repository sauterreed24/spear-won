import sys, numpy as np, subprocess
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from scipy.signal import spectrogram
name = sys.argv[1]; f = '/home/claude/tactics/music/' + name + '.mp3'
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f, '-ac', '1', '-ar', '22050', '/tmp/smp/look.wav'], check=True)
from scipy.io import wavfile; sr, x = wavfile.read('/tmp/smp/look.wav'); x = x.astype(np.float32) / 32768
fr, t, S = spectrogram(x, sr, nperseg=2048, noverlap=1536)
fig, ax = plt.subplots(2, 1, figsize=(14, 7), gridspec_kw={'height_ratios': [3, 1]})
ax[0].pcolormesh(t, fr, 10 * np.log10(S + 1e-12), vmin=-110, vmax=-30, shading='auto', cmap='magma'); ax[0].set_yscale('symlog', linthresh=200); ax[0].set_ylim(30, 11000); ax[0].set_title(name)
w = sr // 4; r = [20 * np.log10(np.sqrt(np.mean(x[i:i + w] ** 2)) + 1e-9) for i in range(0, len(x) - w, w)]
ax[1].plot(np.arange(len(r)) / 4, r); ax[1].set_ylim(-60, 0); ax[1].grid(True)
plt.tight_layout(); plt.savefig('/tmp/smp/' + name + '.png', dpi=70)
r = subprocess.run(['ffmpeg', '-i', f, '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr
print(name, 'I', r.split('I:')[-1].split('LUFS')[0].strip(), 'LRA', r.split('LRA:')[-1].split('LU')[0].strip(), 'TP', r.split('Peak:')[-1].split('dBFS')[0].strip(), 'dur', round(len(x) / sr, 2))
