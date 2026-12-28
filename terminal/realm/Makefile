# The terminal's spells, all in one program. A new .c file here is a new spell; nothing has to be listed.
SRC = $(wildcard *.c)
../../native/realm: $(SRC) realm.h Makefile
	mkdir -p ../../native; $(CC) -O2 -std=gnu17 -Wall -Wextra -Wno-format-truncation $(EXTRA) -o $@ $(SRC) -lm
