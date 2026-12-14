#!/bin/sh
# Works out the next release from the Adminer version and the last v* tag.
#
# Usage: scripts/next-version.sh PATH...
#
# PATHs are what goes into the image: nothing to release unless one of them
# changed since the last tag. The version is Adminer's (the FROM adminer:X.Y.Z
# line of the Dockerfile): a new Adminer is released as vX.Y.Z, any other
# change to the image as vX.Y.Z-N, N counting up from 1.
#
# Writes release=true|false, version (e.g. 6.3.2-1) and base (e.g. 6.3.2) to
# $GITHUB_OUTPUT, or to stdout when it is unset.
set -eu

out=${GITHUB_OUTPUT:-/dev/stdout}
base=$(sed -n 's/^FROM adminer:\([0-9][0-9.]*\)[@ ].*/\1/p' Dockerfile)
if [ -z "$base" ]; then
	echo "No FROM adminer:X.Y.Z line in the Dockerfile" >&2
	exit 1
fi
last=$(git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null || true)

if [ -n "$last" ] && git diff --quiet "$last" HEAD -- "$@"; then
	echo "Nothing to release: no change to $* since $last" >&2
	echo "release=false" >>"$out"
	exit 0
fi

last_base=${last#v}
last_base=${last_base%%-*}
if [ "$last_base" = "$base" ]; then
	suffix=${last#"v$base"}
	suffix=${suffix#-}
	version=$base-$((${suffix:-0} + 1))
else
	version=$base
fi

echo "Releasing $version (last release: ${last:-none})" >&2
echo "release=true" >>"$out"
echo "version=$version" >>"$out"
echo "base=$base" >>"$out"
