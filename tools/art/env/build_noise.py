"""Bakes the small tileable noise textures the battlefield shaders use. Pure numpy, no downloads.

  game/assets/env/water/water_normal.png   512x512 tileable wave normal map (OpenGL convention)
  game/assets/env/ground/macro_noise.png   256x256 tileable RGBA value noise, four independent channels
Run: python3 -I tools/art/env/build_noise.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/assets/env")


def spectral(n: int, power: float, seed: int, aniso: tuple[float, float] = (1.0, 1.0), kmin: float = 1.0, kmax: float = 1e9) -> np.ndarray:
    """Tileable noise by filtering white noise in frequency space (power-law spectrum)."""
    rng = np.random.default_rng(seed)
    white = rng.standard_normal((n, n))
    f = np.fft.fft2(white)
    ky = np.fft.fftfreq(n)[:, None] * n * aniso[1]
    kx = np.fft.fftfreq(n)[None, :] * n * aniso[0]
    k = np.sqrt(kx * kx + ky * ky)
    k[0, 0] = 1.0
    amp = 1.0 / np.power(k, power)
    amp[(k < kmin) | (k > kmax)] = 0.0
    amp[0, 0] = 0.0
    h = np.real(np.fft.ifft2(f * amp))
    h -= h.min()
    return h / max(h.max(), 1e-9)


def water_normal() -> None:
    n = 512
    # long swell along one axis plus choppy cross waves; sharpened crests read as water rather than noise
    swell = spectral(n, 2.2, 3, aniso=(0.6, 1.6), kmin=2, kmax=40)
    chop = spectral(n, 1.6, 9, kmin=6, kmax=120)
    h = 1.0 - np.abs(swell * 2.0 - 1.0)  # ridged crests
    h = h ** 1.5 * 0.7 + chop * 0.3
    gy, gx = np.gradient(h * 9.0)
    # wrap the gradient at the borders so the map tiles
    gx[:, 0] = (h[:, 1] - h[:, -1]) * 9.0 / 2
    gx[:, -1] = (h[:, 0] - h[:, -2]) * 9.0 / 2
    gy[0, :] = (h[1, :] - h[-1, :]) * 9.0 / 2
    gy[-1, :] = (h[0, :] - h[-2, :]) * 9.0 / 2
    nx, ny, nz = -gx, gy, np.ones_like(h)  # OpenGL: green up
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx / ln, ny / ln, nz / ln], -1) * 0.5 + 0.5
    os.makedirs(os.path.join(ROOT, "water"), exist_ok=True)
    Image.fromarray((rgb * 255).astype(np.uint8), "RGB").save(os.path.join(ROOT, "water/water_normal.png"))


def macro() -> None:
    n = 256
    ch = [spectral(n, 1.8, s, kmin=1, kmax=48) for s in (11, 12, 13, 14)]
    rgba = np.stack(ch, -1)
    os.makedirs(os.path.join(ROOT, "ground"), exist_ok=True)
    Image.fromarray((rgba * 255).astype(np.uint8), "RGBA").save(os.path.join(ROOT, "ground/macro_noise.png"))


if __name__ == "__main__":
    water_normal()
    macro()
    print("ok")
