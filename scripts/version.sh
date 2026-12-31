#!/bin/bash
# Prints the version of this tree, in the form that version.blood gives it.
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(sed -n 's/.*VERSION: str = "\(.*\)"/\1/p' version.blood)"
build="$(sed -n 's/.*BUILD: u64 = \([0-9]*\)$/\1/p' version.blood)"
[ "$build" = 0 ] || version="${version%.*}.$((${version##*.} + 1))-nightly.$build"
echo "$version"
