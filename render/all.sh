#!/bin/bash
# Renders the whole art pack (42 pictures). Slow, and only needed after changing a scene: the finished pack ships in art/.
cd "$(dirname "$(realpath "$0")")"; make -s || exit 1; N=../native/scene; A=../art; export MOSS_THREADS=${MOSS_THREADS:-$(nproc)}
mkdir -p $A/scenes ../shell/worlds/thumbs; ../bin/mosslight-style art; ../bin/mosslight-style icons
one(){ [ -s "$A/scenes/$1-$2.json" ] || $N $1 $2 1440 810 "$A/scenes/$1-$2" || echo "failed $1 $2"; [ -s "../shell/worlds/thumbs/$1.png" ] || $N resize "$A/scenes/$1-$2-bg.png" 256 144 "../shell/worlds/thumbs/$1.png"; }
one hold dusk; one forest dusk; one circle night; one tumble day; one raven night; one village night; one isles day
one oasis dusk; one harbour day
for w in station cavern ruins archive glowcap cogspire; do one $w day; done
for p in night dusk day dawn; do for w in forest village hold isles circle tumble raven oasis harbour; do one $w $p; done; done
echo finished
