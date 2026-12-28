#!/bin/bash
# fetch.sh ADDRESS TAG FOLDER: gets the source of another project, patiently, because servers have bad moments.
for wait in 5 15 30 60 0; do
  rm -rf -- "$3"; git -c advice.detachedHead=false clone -q --depth 1 -b "$2" "$1" "$3" && exit 0
  [ $wait = 0 ] || { echo "$1 does not answer; trying again in $wait seconds." >&2; sleep "$wait"; }
done
exit 1
