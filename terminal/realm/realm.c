/* realm SPELL [...]: casts it. Without a spell: the spellbook. */
#include "realm.h"

struct spell *spells;
void spell_add(struct spell *s) { struct spell **at = &spells; while (*at && ((*at)->order < s->order || ((*at)->order == s->order && strcmp((*at)->name, s->name) < 0))) at = &(*at)->next; s->next = *at; *at = s; }
int main(int argc, char **argv) {
	const char *want = argc > 1 ? argv[1] : "spells";
	if (!strcmp(want, "--version")) { puts("realm for Mosslight"); return 0; }
	for (struct spell *s = spells; s; s = s->next) if (!strcmp(s->name, want)) return s->run(argc > 1 ? argc - 1 : 1, argc > 1 ? argv + 1 : argv);
	fprintf(stderr, "There is no spell called \"%s\". The book of all of them: spells\n", want); return 127;
}
