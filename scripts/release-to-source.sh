#!/bin/bash
# Copies a published GitHub release, with its notes and files, to source.tanstack.com. GitHub sync brings
# the tags there, but no releases. Needs `gh` and a signed-in `src`. Usage: scripts/release-to-source.sh v0.2.0
set -euo pipefail
tag="$1"
repo=roderik/bloodson
src="$(command -v src || echo "$HOME/.source/bin/src")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
# Outside the clone, so that neither tool guesses the repository from a remote.
cd "$work"
mkdir files
gh release download "$tag" --repo "$repo" --dir files
gh release view "$tag" --repo "$repo" --json body --jq .body > notes.md
title="$(gh release view "$tag" --repo "$repo" --json name --jq .name)"
pre=()
[ "$(gh release view "$tag" --repo "$repo" --json isPrerelease --jq .isPrerelease)" = false ] || pre=(--prerelease)
(cd files && shasum -a 256 -c ./*.sha256)
"$src" release create "$tag" files/* --repo "$repo" --title "$title" --notes-file notes.md ${pre[@]+"${pre[@]}"}
