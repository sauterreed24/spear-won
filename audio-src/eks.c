// Extended Karplus-Strong string renderer: polyphonic note list -> mono float32 DI signal.
// line: start dur f0 vel mute bright f1 glide_t vibd vibr vibdelay pickpos seed
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define FS 44100.0
#define BUF 8192
static unsigned int rs = 1;
static float frand(void) { rs = rs * 1664525u + 1013904223u; return ((rs >> 8) & 0xFFFF) / 32768.0f - 1.0f; }
int main(int argc, char **argv) {
  if (argc < 4) { fprintf(stderr, "eks notes.txt out.f32 total_sec\n"); return 1; }
  FILE *fi = fopen(argv[1], "r"); double total = atof(argv[3]); long NT = (long)(total * FS) + 1;
  float *out = calloc(NT, sizeof(float)); float *buf = malloc(BUF * sizeof(float)); float *exc = malloc(BUF * sizeof(float));
  double st, du, f0, vel, mute, bright, f1, gt, vd, vr, vdel, pp; unsigned int seed; int n = 0;
  while (fscanf(fi, "%lf %lf %lf %lf %lf %lf %lf %lf %lf %lf %lf %lf %u", &st, &du, &f0, &vel, &mute, &bright, &f1, &gt, &vd, &vr, &vdel, &pp, &seed) == 13) {
    n++; rs = seed * 2654435761u + 12345;
    memset(buf, 0, BUF * sizeof(float));
    double D0 = FS / f0; int P = (int)(D0 + 0.5); if (P < 2) P = 2; if (P > BUF / 2) P = BUF / 2;
    // excitation: one period of noise, lowpassed by pick hardness, combed by pick position
    float lpx = 0; double ha = 0.15 + 0.6 * (1.0 - bright); // smaller = brighter pick
    for (int k = 0; k < P; k++) { float x = frand(); lpx += (1.0 - ha) * (x - lpx); exc[k] = lpx; }
    int pq = (int)(pp * P); if (pq < 1) pq = 1;
    for (int k = P - 1; k >= pq; k--) exc[k] -= exc[k - pq];
    float mean = 0; for (int k = 0; k < P; k++) mean += exc[k]; mean /= P; float pk = 1e-6f; for (int k = 0; k < P; k++) { exc[k] -= mean; if (fabsf(exc[k]) > pk) pk = fabsf(exc[k]); }
    for (int k = 0; k < P; k++) exc[k] *= (float)(vel / pk);
    // loop parameters
    double T60 = mute > 0.5 ? 0.09 + 0.08 * bright : (2.6 + 2.0 * (110.0 / f0 > 1 ? 1 : 110.0 / f0)) * (0.6 + 0.6 * bright);
    if (mute > 1.5) T60 = 14.0; // feedback sustain for leads
    double a = mute > 0.5 ? 0.55 : 0.08 + 0.32 * (1.0 - bright); // loop lowpass coefficient
    long i0 = (long)(st * FS); long L = (long)((du + 0.25) * FS); long Lnote = (long)(du * FS);
    int w = 0; float lp = 0, dcx = 0, dcy = 0; double ph = 0;
    for (long i = 0; i < L && i0 + i < NT; i++) {
      double t = i / FS;
      double f = f0; if (gt > 0 && f1 > 0) { double k = t / gt; if (k > 1) k = 1; k = k * k * (3 - 2 * k); f = f0 * pow(f1 / f0, k); }
      if (vd > 0 && t > vdel) { double ramp = (t - vdel) / 0.25; if (ramp > 1) ramp = 1; ph += 2 * M_PI * vr / FS; f *= pow(2.0, vd * ramp * sin(ph) / 12.0); }
      double rel = i > Lnote;
      double T = rel ? 0.045 : T60; double g = pow(10.0, -3.0 / (T * f)); double aa = rel ? 0.7 : a;
      double D = FS / f - aa / (1.0 - aa); if (D < 2) D = 2; if (D > BUF - 4) D = BUF - 4;
      // cubic Lagrange read
      double rp = w - D; while (rp < 0) rp += BUF; int ri = (int)rp; double fr = rp - ri;
      float y0 = buf[(ri - 1 + BUF) % BUF], y1 = buf[ri % BUF], y2 = buf[(ri + 1) % BUF], y3 = buf[(ri + 2) % BUF];
      double c0 = y1, c1 = y2 - y0 / 3.0 - y1 / 2.0 - y3 / 6.0, c2 = (y0 + y2) / 2.0 - y1, c3 = (y3 - y0) / 6.0 + (y1 - y2) / 2.0;
      double r = ((c3 * fr + c2) * fr + c1) * fr + c0;
      lp = (float)((1.0 - aa) * r + aa * lp);
      float in = i < P ? exc[i] : 0.0f;
      float y = in + (float)(g * lp);
      buf[w] = y; w = (w + 1) % BUF;
      // dc blocker
      float o = y - dcx + 0.995f * dcy; dcx = y; dcy = o;
      double env = i < 40 ? i / 40.0 : 1.0; if (i > L - 400) env *= (L - i) / 400.0;
      out[i0 + i] += (float)(o * env);
    }
  }
  FILE *fo = fopen(argv[2], "wb"); fwrite(out, sizeof(float), NT, fo); fclose(fo);
  fprintf(stderr, "%d notes, %.1fs\n", n, total); return 0;
}
