/* A fire to sit by, wherever you are. */
#include "realm.h"

static const char *HUM[] = { "Mmm. Warm.", "Listen. Nothing. Lovely.", "One more log?", "I could stay here.", "That star moved. No, that was me.", "Tell me the one about the lost key.", "The tea is nearly ready.", "Good fire. Well done, us." };
SPELL(camp, 200, "camp [MINUTES]", "Sit by the fire with your companion. With a number, until that time is up") {
	double minutes = argc > 1 ? atof(argv[1]) : 0; if (minutes < 0 || minutes > 600 || (argc > 1 && !minutes)) { fprintf(stderr, "For how many minutes? For example: camp 25\n"); return 1; }
	if (!tty) return 1;
	char name[80], f[80]; snprintf(f, sizeof f, "friends/%s", companion(name, sizeof name)); Book *pal = book(f); if (!pal) pal = book("friends/fox");
	Fire fire = { 0 }; stage_full(); World *o = NULL; Lamp *flame = NULL; unsigned seed = rnd(1 << 30); double t0 = now(), last = 0, logs = 0, happy = -9, spoke = 8, until = 0, ended = 0, moved = 0; const char *line = NULL; struct { float x, y, age; } spark[14] = { 0 }; bool words = true, paid = false;
	for (int k = K_SIZE;; k = key(unfocused ? 250 : 80)) {
		double t = now() - t0;
		if (k == K_ESC || k == 'q' || k == K_GONE) break;
		if (k == K_SIZE) { world_free(o); int g = MAX(3, MIN(7, H / 4)); world_clearing = MIN(30, W / 4); o = world_make(world_id, W, H, g, seed); for (int i = 0; i < 3; i++) o->amb[i] *= day_phase() ? .55f : .7f; o->top = scale(o->top, .6f, .6f, .6f); for (int i = 0; i < W * H; i++) o->behind[i] = scale(o->behind[i], .62f, .62f, .68f); flame = lamp(o, 0, 0, 0xffa552, 2.4f); }
		if (k) moved = t;
		if (k == ' ' || k == '\n') { logs = MIN(3, logs + 1); for (int i = 0; i < LEN(spark); i++) spark[i].age = 0; }
		if (k == 'p' && t - happy > 1.6) { happy = t; tell("pet", NULL); }
		if (k == 'h') words = !words;
		float dt = t - last; last = t; logs = MAX(0, logs - dt * .05); world_step(o, dt);
		int land = H - o->ground, fy = land + 1, fx = W / 2; bool sleepy = t - moved > 90 && t - happy > 20; Art *a = pose(pal, t - happy < 1.8 ? "happy" : sleepy ? "asleep" : "awake");
		float breath = .94f + .06f * sinf(t * 1.9f) + .04f * sinf(t * 5.3f); flame->x = fx; flame->y = fy - 2; flame->power = (2.1f + .5f * logs) * breath;
		o->guests = 0; if (a) o->guest[o->guests++] = (Guest){ a, fx + 13, fy + 1 - a->h, true };
		world_draw(o, t, t < 1.6 ? .2f + .8f * t / 1.6f : 1);
		/* logs, stones, and the fire itself */
		for (int i = 0; i < 6 && (int)logs > 0; i++) if (i < (int)logs * 2) fire.heat[0][4 + i] = MIN(1.2f, fire.heat[0][4 + i] + .1f);
		fire_draw(&fire, fx, fy - 1, t);
		text(fx - 6, fy, 0xb0673a, "_/=\\_/==\\_/="); text(fx - 7, fy + 1, 0x7a6a62, "(_)(__)(_)(__)"); for (int i = -4; i < 5; i++) if (fire.heat[0][7 + i] > .6f && (i & 1)) put(fx + i, fy, '*', 0xff9a3c);
		for (int i = 0; i < LEN(spark); i++) {   /* sparks */
			if (spark[i].age <= 0) { if (rndf() > .06f + .2f * (logs > 2)) continue; spark[i].x = fx + (rndf() - .5f) * 6; spark[i].y = fy - 5; spark[i].age = 1; }
			spark[i].y -= dt * (1.2f + (i % 3) * .5f); spark[i].x += dt * sinf(t + i) * 1.6f; spark[i].age -= dt * .32f; if (spark[i].age > 0 && spark[i].y > 0) put(spark[i].x, spark[i].y, spark[i].age > .5f ? '.' : 0xb7, mix(th.bg, 0xffb050, spark[i].age)); else spark[i].age = 0;
		}
		if (!sleepy && t > spoke) { line = HUM[rnd(LEN(HUM))]; until = t + 5; spoke = t + 40 + rnd(60); }
		if (line && t < until && a) { int n = wide(line), x = MIN(W - n - 5, fx + 14), y = fy - a->h - 3; frame(x, y, n + 4, 3, th.edge, mix(th.bg, th.edge, .2f)); text(x + 2, y + 1, th.text, "%s", line); }
		if (minutes) {
			double left = MAX(0, minutes * 60 - t); int s = (int)ceil(left); centre(1, left ? th.accent : 0xffffff, left ? "%d:%02d" : "The time is up", s / 60, s % 60);
			int w = MIN(40, W - 8); gauge((W - w) / 2, 2, w, left / (minutes * 60), th.accent, mix(th.bg, th.edge, .3f));
			if (!left && !paid) { paid = true; ended = t; printf("\a"); fflush(stdout); if (minutes >= 10) { char x[16]; snprintf(x, sizeof x, "%d", MIN(25, (int)(minutes / 2))); tell("reward", x, minutes >= 20 ? "2" : "1", "Time by the fire", NULL); } else tell("notice", "The time is up", "The fire has burned down.", NULL); }
			if (ended && t - ended > 600) break;
		}
		if (words && (t < 9 || t - moved < 6)) centre(H - 1, mix(th.bg, th.dim, .7f), "space  a log     p  pet %s     h  hide this     q  leave", name);
		show();
	}
	curtain(); return 0;
}
