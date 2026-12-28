#!/bin/bash
# Publishes a new release:   tools/release.sh 1.1.0
# First write what is new under "## 1.1.0" in CHANGELOG.md. GitHub makes the release page from it
# (.github/workflows/release.yml), and mosslight-update offers it to everybody.
cd "$(dirname "$(realpath "$0")")/.." || exit 1
stop() { echo "$1" >&2; exit 1; }
v=$1; [[ $v =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || stop "Which version? For example: tools/release.sh 1.1.0 (now: $(cat VERSION))"
[ "$(git symbolic-ref -q --short HEAD)" = main ] || stop "Releases are made from main."
git rev-parse -q --verify "refs/tags/v$v" > /dev/null && stop "v$v exists already."
other=$(git status --porcelain | grep -vE '^.. (CHANGELOG\.md|VERSION)$'); [ -z "$other" ] || stop "Commit these first:"$'\n'"$other"
git fetch -q origin main && [ "$(git rev-list --count HEAD..origin/main)" = 0 ] || stop "GitHub has something this copy does not. First: git pull --rebase"
old=$(cat VERSION); echo "$v" > VERSION
tests/check.sh || { echo "$old" > VERSION; stop "Not released."; }
git add VERSION CHANGELOG.md; git diff --cached --quiet || git commit -qm "Release $v"
git tag -a "v$v" -m "Mosslight $v" && git push -q origin main "v$v" && echo "v$v is on its way."
