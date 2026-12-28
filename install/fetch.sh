#!/bin/bash
# fetch.sh ADDRESS TAG FOLDER: gets the source of another project. Servers have bad moments, so it tries three
# times, gives up on one that only keeps us waiting, and says what is going on (on descriptor 3 if there is one).
{ : >&3; } 2> /dev/null || exec 3>&2
for wait in 5 15 0; do
  rm -rf -- "$3"
  git -c advice.detachedHead=false -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone -q --depth 1 -b "$2" "$1" "$3" && exit 0
  [ $wait = 0 ] || { echo "    ${1%/*} does not answer; trying again in $wait seconds." >&3; sleep "$wait"; }
done
echo "    ${1%/*} still does not answer; going on without it." >&3
exit 1
