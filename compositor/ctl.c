// SPDX-License-Identifier: GPL-2.0-only
/*
 * Mosslight: lets the shell act on the window in front. bin/mosslight-ctl writes one line to
 * $XDG_RUNTIME_DIR/mosslight-ctl.<pid of labwc> and sends SIGUSR1. Only the commands below work:
 *     send N | go N | snap left|right|up|down | top | sticky
 *     peek, then the app id and the title on lines of their own: saves mosslight-peek.<pid>.ppm
 *     a fourth line may say how large it may be, as WIDTH HEIGHT
 */
#define _POSIX_C_SOURCE 200809L
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "action.h"
#include "anim.h"
#include "labwc.h"
#include "view.h"

static int
handle_ctl(int sig, void *data)
{
	char path[4096], cmd[16] = "", arg[16] = "";
	const char *dir = getenv("XDG_RUNTIME_DIR");
	if (!dir) {
		return 0;
	}
	snprintf(path, sizeof(path), "%s/mosslight-ctl.%d", dir, (int)getpid());
	FILE *f = fopen(path, "r");
	if (!f) {
		return 0;
	}
	int n = fscanf(f, "%15s%15[^\n]", cmd, arg);
	if (n > 1) {
		memmove(arg, arg + strspn(arg, " "), strlen(arg + strspn(arg, " ")) + 1);
	}
	char id[256] = "", title[1024] = "", size[32] = "";
	int wide = 268, high = 180;
	if (!strcmp(cmd, "peek") && fgetc(f) != EOF && fgets(id, sizeof(id), f)) {
		if (!fgets(title, sizeof(title), f)) {
			title[0] = 0;
		}
		if (fgets(size, sizeof(size), f) && sscanf(size, "%d %d", &wide, &high) == 2) {
			wide = wide < 32 ? 32 : wide > 1024 ? 1024 : wide;
			high = high < 32 ? 32 : high > 1024 ? 1024 : high;
		} else {
			wide = 268;
			high = 180;
		}
	}
	fclose(f);
	unlink(path);
	if (id[0]) {
		id[strcspn(id, "\n")] = 0;
		title[strcspn(title, "\n")] = 0;
		snprintf(path, sizeof(path), "%s/mosslight-peek.%d.ppm", dir, (int)getpid());
		struct view *view;
		wl_list_for_each(view, &server.views, link) {
			if (view->mapped && !strcmp(view->app_id, id)
					&& !strncmp(view->title, title, sizeof(title) - 2)) {
				anim_save_picture(view, path, wide, high);
				break;
			}
		}
		return 0;
	}
	static const struct { const char *cmd, *action, *key; } known[] = {
		{ "send", "SendToDesktop", "to" }, { "go", "GoToDesktop", "to" },
		{ "snap", "SnapToEdge", "direction" }, { "top", "ToggleAlwaysOnTop", NULL },
		{ "sticky", "ToggleOmnipresent", NULL },
	};
	for (size_t i = 0; n > 0 && i < sizeof(known) / sizeof(*known); i++) {
		if (strcmp(cmd, known[i].cmd) || (known[i].key && n < 2)) {
			continue;
		}
		struct action *a = action_create(known[i].action);
		if (!a) {
			break;
		}
		if (known[i].key) {
			action_arg_from_xml_node(a, known[i].key, arg);
		}
		if (!strcmp(cmd, "send")) {
			action_arg_from_xml_node(a, "follow", "no");
		}
		struct wl_list list;
		wl_list_init(&list);
		wl_list_insert(&list, &a->link);
		if (action_is_valid(a)) {
			actions_run(NULL, &list, NULL);
		}
		action_list_free(&list);
		break;
	}
	return 0;
}

void
ctl_init(void)
{
	wl_event_loop_add_signal(server.wl_event_loop, SIGUSR1, handle_ctl, NULL);
}
