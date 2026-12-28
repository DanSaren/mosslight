// The music: a small synthesiser and one original tune, "Lantern Waltz". Writes a stereo FLAC.
//   native/music OUT.flac       To change the tune, edit the notes below; to add one, copy the SONG block.
#include <math.h>
#include <sndfile.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define SR 48000
#define TAU 6.283185307179586
static float *L, *R, *WL, *WR; static long N;            // dry mix, and what goes to the room
static unsigned seed = 11; static double rnd(void) { seed = seed * 1103515245u + 12345u; return (seed >> 16 & 32767) / 32767.; }
static double hz(double m) { return 440 * pow(2, (m - 69) / 12); }
static void put(long i, double v, double pan, double wet) { if (i < 0 || i >= N) return; double l = cos((pan + 1) * TAU / 8), r = sin((pan + 1) * TAU / 8); L[i] += v * l; R[i] += v * r; WL[i] += v * l * wet; WR[i] += v * r * wet; }

// a struck bar: partials of a real music box comb, the high ones dying first
static void box(double t, double m, double vol, double pan) { double f = hz(m); static const double P[4][3] = {{1, 1, 1}, {2.0, .22, .55}, {3.01, .10, .30}, {5.42, .05, .10}}; double dur = 3.2 * pow(.5, (m - 72) / 24);
    for (int p = 0; p < 4; p++) { if (f * P[p][0] > 15000) continue; double w = TAU * f * P[p][0] / SR; long s = t * SR, n = dur * P[p][2] * 1.8 * SR; for (long i = 0; i < n; i++) { double e = exp(-4.6 * i / (double)n) * (1 - exp(-i / 90.)) * (i > n - 400 ? (n - i) / 400. : 1); put(s + i, vol * P[p][1] * e * sin(w * i), pan, .55); } } }
// a plucked string with a warm body (Karplus-Strong, tuned with a fractional delay)
static void harp(double t, double m, double vol, double pan) { double f = hz(m), d = SR / f - .5; int len = (int)d; double fr = d - len; double *b = calloc(len + 2, 8); double lp = 0; for (int i = 0; i <= len; i++) { lp += .45 * ((rnd() * 2 - 1) - lp); b[i] = lp; } double mean = 0; for (int i = 0; i <= len; i++) mean += b[i] / (len + 1); for (int i = 0; i <= len; i++) b[i] -= mean;
    long s = t * SR, n = 2.8 * SR; int k = 0; double prev = 0, y1 = 0; double keep = pow(.001, 1 / (f * 2.6)); for (long i = 0; i < n; i++) { int j = (k + 1) % (len + 1); double x = b[k] * (1 - fr) + b[j] * fr; double y = keep * (.5 * x + .5 * prev); prev = x; b[k] = y; k = j; y1 += .35 * (y - y1); put(s + i, vol * 2.4 * y1 * (i < 60 ? i / 60. : 1) * (i > n - 2000 ? (n - i) / 2000. : 1), pan, .4); } free(b); }
// a soft choir of slightly detuned voices that breathe in and out
static void pad(double t, double dur, double m, double vol, double pan) { long s = t * SR, n = (dur + 1.4) * SR, a = .9 * SR, r = 1.6 * SR; for (int v = 0; v < 3; v++) { double f = hz(m) * (1 + (v - 1) * .0023), ph = rnd() * TAU, w = TAU * f / SR; for (long i = 0; i < n; i++) { double e = i < a ? .5 - .5 * cos(TAU / 2 * i / a) : 1; if (i > n - r) e *= .5 - .5 * cos(TAU / 2 * (n - i) / r); double q = ph + w * i; put(s + i, vol * e * (sin(q) + .28 * sin(2 * q) + .10 * sin(3 * q)) / 3, pan + (v - 1) * .5, .7); } } }
// a wooden flute with a little breath and late vibrato
static void flute(double t, double dur, double m, double vol, double pan) { double f = hz(m), ph = 0, nz = 0, nz2 = 0; long s = t * SR, n = (dur + .12) * SR; for (long i = 0; i < n; i++) { double sec = i / (double)SR, vb = .0045 * sin(TAU * 4.9 * sec) * fmin(1, fmax(0, (sec - .25) * 2.5)); ph += TAU * f * (1 + vb) / SR; double e = fmin(1, sec / .07) * fmin(1, (n - i) / (.13 * SR)); nz += .25 * ((rnd() * 2 - 1) - nz); nz2 += .05 * (nz - nz2); put(s + i, vol * e * (sin(ph) + .20 * sin(2 * ph) + .06 * sin(3 * ph) + .10 * (nz - nz2)), pan, .6); } }

// ---- the room: eight feedback delays, softly damped
static void room(double wet) { static const int D[8] = {1499, 1777, 2053, 2371, 2689, 3001, 3331, 3719}; float *b[8]; int p[8] = {0}; double lp[8] = {0}; for (int i = 0; i < 8; i++) b[i] = calloc(D[i], 4); for (long n = 0; n < N; n++) { double o[8], s = 0; for (int i = 0; i < 8; i++) { lp[i] += .42 * (b[i][p[i]] - lp[i]); o[i] = lp[i]; s += o[i]; } s *= .25; double l = 0, r = 0; for (int i = 0; i < 8; i++) { b[i][p[i]] = (i & 1 ? WR[n] : WL[n]) * .35 + .86 * (o[i] - s); if (++p[i] == D[i]) p[i] = 0; if (i & 1) r += o[i] * (i & 2 ? -1 : 1); else l += o[i] * (i & 2 ? -1 : 1); } L[n] += wet * l; R[n] += wet * r; } for (int i = 0; i < 8; i++) free(b[i]); }

// ---- Lantern Waltz, in A minor. Three beats to a bar. Notes are midi numbers; 0 is a rest; { beat length, note }.
typedef struct { double len; int n; } nt;
static const int Am[] = {45, 52, 57, 60, 64, 69}, F[] = {41, 48, 53, 57, 60, 65}, C[] = {48, 52, 55, 60, 64, 67}, G[] = {43, 50, 55, 59, 62, 67}, Dm[] = {50, 53, 57, 62, 65, 69}, E7[] = {40, 47, 56, 59, 62, 64}, Em[] = {40, 47, 55, 59, 64, 67};
static const int *CA[] = {Am, F, C, G, Am, F, Dm, E7}, *CB[] = {F, G, Em, Am, F, G, E7, Am};
static const nt A1[] = {{2, 76}, {1, 81}, {1.5, 84}, {.5, 83}, {1, 81}, {2, 79}, {1, 76}, {1, 74}, {1, 76}, {1, 79}, {2, 76}, {1, 81}, {1, 84}, {1, 86}, {1, 84}, {1.5, 81}, {.5, 77}, {1, 74}, {3, 76}, {0, 0}};
static const nt B1[] = {{1, 81}, {1, 84}, {1, 89}, {2, 86}, {1, 83}, {1, 79}, {1, 83}, {1, 88}, {2, 84}, {1, 81}, {1.5, 81}, {.5, 79}, {1, 77}, {1, 79}, {1, 81}, {1, 83}, {2, 80}, {1, 83}, {3, 81}, {0, 0}};
static double beat = 60 / 84.; static double feel(void) { return (rnd() - .5) * .012; }
static void chords(double t, const int **c, int bars, double h, double p) { static const int pat[6] = {0, 2, 3, 5, 4, 3}; for (int b = 0; b < bars; b++) { double s = t + b * 3 * beat; for (int i = 0; i < 6; i++) harp(s + i * beat / 2 + feel(), c[b][pat[i]] + 12 * (i > 0 && 0), h * (i ? .72 : 1) * (.92 + .16 * rnd()), -.35 + i * .12); if (p > 0) for (int i = 1; i < 5; i++) pad(s, 3 * beat, c[b][i], p, 0); } }
static void tune(double t, const nt *m, int who, int up, double vol) { for (; m->len; m++) { if (m->n) { if (who == 0) box(t + feel(), m->n + up, vol * (.9 + .2 * rnd()), .18); else flute(t + feel(), m->len * beat * .96, m->n + up, vol, -.12); } t += m->len * beat; } }
int main(int c, char **v) { if (c < 2) return 2; double bar = 3 * beat, len = 44 * bar + 5; N = len * SR; L = calloc(N, 4); R = calloc(N, 4); WL = calloc(N, 4); WR = calloc(N, 4); double t = .4;
    chords(t, CA, 4, .30, 0); t += 4 * bar;
    chords(t, CA, 8, .30, .045); tune(t, A1, 0, 0, .30); t += 8 * bar;
    chords(t, CB, 8, .32, .055); tune(t, B1, 0, 0, .30); t += 8 * bar;
    chords(t, CA, 8, .30, .060); tune(t, A1, 1, -12, .20); for (int b = 0; b < 8; b++) { box(t + (b * 3 + 2) * beat, CA[b][5] + 24, .07, .5); box(t + (b * 3 + 2.5) * beat, CA[b][4] + 24, .05, -.5); } t += 8 * bar;
    chords(t, CB, 8, .32, .060); tune(t, B1, 1, -12, .17); tune(t, B1, 0, 0, .19); t += 8 * bar;
    chords(t, CA, 4, .26, .04); static const nt end[] = {{2, 76}, {1, 81}, {3, 84}, {2, 79}, {1, 76}, {3, 74}, {3, 69}, {0, 0}}; tune(t, end, 0, 0, .22); t += 4 * bar; static const int last[] = {45, 52, 57, 60, 64, 69, 76, 81}; for (int i = 0; i < 8; i++) (i < 6 ? harp : box)(t + i * .11, last[i], i < 6 ? .26 : .14, -.4 + i * .1);
    room(.55); double pk = 0; for (long i = 0; i < N; i++) { pk = fmax(pk, fmax(fabs(L[i]), fabs(R[i]))); } double k = .63 / pk; long f = 2.5 * SR; float *o = malloc(N * 8); for (long i = 0; i < N; i++) { double e = i > N - f ? (N - i) / (double)f : 1; o[i * 2] = L[i] * k * e * e; o[i * 2 + 1] = R[i] * k * e * e; }
    SF_INFO in = {0}; in.samplerate = SR; in.channels = 2; in.format = SF_FORMAT_FLAC | SF_FORMAT_PCM_16; SNDFILE *s = sf_open(v[1], SFM_WRITE, &in); if (!s) { fprintf(stderr, "%s\n", sf_strerror(0)); return 1; } sf_writef_float(s, o, N); return sf_close(s); }
