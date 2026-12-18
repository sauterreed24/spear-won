import numpy as np, subprocess, glob, json
from scipy.io import wavfile
from engine import bands, TARGET
for f in sorted(glob.glob('/home/claude/tactics/music/*.mp3')):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f, '/tmp/an.wav']); sr, x = wavfile.read('/tmp/an.wav'); x = x.T.astype(float) / 32768
    r = subprocess.run(['ffmpeg', '-i', f, '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr
    I = r.split('I:')[-1].split('LUFS')[0].strip(); P = r.split('Peak:')[-1].split('dBFS')[0].strip()
    b = bands(x); dev = [round(v - t, 1) for v, (_, t) in zip(b, TARGET)]
    # loop seam: compare RMS of last 50 ms vs first 50 ms, and sample jump
    n = int(0.05 * sr); seam = 20 * np.log10((np.sqrt(np.mean(x[:, -n:] ** 2)) + 1e-9) / (np.sqrt(np.mean(x[:, :n] ** 2)) + 1e-9))
    jump = np.max(np.abs(x[:, 0] - x[:, -1]))
    print(f'{f.split("/")[-1]:14s} {len(x[0])/sr:6.1f}s I={I} TP={P} seamRMS={seam:+.1f}dB jump={jump:.3f} banddev={dev}')
