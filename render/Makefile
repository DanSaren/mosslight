# Builds the two small native helpers. Needs gcc and zlib.
CFLAGS = -O3 -march=native -ffast-math -pthread -Wno-format-truncation
# without this, make would copy all.sh to a file called "all"
.PHONY: all
all: ../native/scene ../native/stat ../native/music
../native/music: music.c
	mkdir -p ../native; $(CC) -O3 -Wno-misleading-indentation -o $@ music.c -lsndfile -lm
../native/scene: scene.c core.h scenes.h scenes-more.h sprites.h friends.h icons.h icons-more.h
	mkdir -p ../native; $(CC) $(CFLAGS) -o $@ scene.c -lz -lm
../native/stat: stat.c
	mkdir -p ../native; $(CC) -O2 -Wall -Wno-format-truncation -o $@ stat.c
