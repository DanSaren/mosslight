# Builds the two small native helpers. Needs gcc and zlib.
CFLAGS = -O3 -march=native -ffast-math -pthread -Wno-format-truncation
# without this, make would copy all.sh to a file called "all"
.PHONY: all
all: ../native/scene ../native/stat ../native/music
# the painter of the worlds is only needed to paint them again: make worlds
.PHONY: worlds
worlds: ../native/worlds
../native/worlds: worlds.c worlds-sky.h worlds-light.h worlds-brush.h world.h shapes.h pictures.h $(wildcard worlds/*.c worlds/*.h)
	mkdir -p ../native; $(CC) $(CFLAGS) -Wno-unused-function -o $@ worlds.c $(wildcard worlds/*.c) -I. -ljpeg -lz -lm
../native/music: music.c
	mkdir -p ../native; $(CC) -O3 -Wno-misleading-indentation -o $@ music.c -lsndfile -lm
../native/scene: scene.c core.h shapes.h pictures.h sprites.h friends.h icons.h icons-more.h
	mkdir -p ../native; $(CC) $(CFLAGS) -o $@ scene.c -ljpeg -lz -lm
../native/stat: stat.c
	mkdir -p ../native; $(CC) -O2 -Wall -Wno-format-truncation -o $@ stat.c
