#!/bin/sh
#
# sync-site.sh - put the latest build of libreaxolotl.xyz on this server.
#
# Run it by hand on the web server whenever you want the server to catch up
# with what GitHub has built:
#
#     sh sync-site.sh                    # update /usr/local/www/libreaxolotl.xyz
#     sh sync-site.sh /some/other/dir    # update a different directory
#
# What it does:
#   1. downloads the "site" branch (finished HTML and CSS only) as a tarball,
#   2. unpacks it in a temporary directory and checks it looks like the site,
#   3. moves the new copy into place, keeping the old one next to it as
#      "<directory>.previous" so you can roll back.
#
# If anything goes wrong it stops with an error and the live site is left
# exactly as it was.
#
# It needs only what FreeBSD ships in the base system: sh, fetch and tar.
# (Where fetch does not exist, curl is used instead.) No git, no Hugo.
# Run it as a user that may write to the parent of the destination directory,
# normally root.
#
# Settings, all optional:
#   first argument or SITE_DEST   directory the web server serves
#   SITE_URL                      where to download the tarball from

set -eu
umask 022
LC_ALL=C
export LC_ALL

DEFAULT_DEST=/usr/local/www/libreaxolotl.xyz
DEFAULT_URL=https://github.com/lunarminus/libreaxolotl.xyz/archive/refs/heads/site.tar.gz

say() {
	printf 'sync-site: %s\n' "$*"
}

die() {
	printf 'sync-site: ERROR: %s\n' "$*" >&2
	printf 'sync-site: nothing was changed; the live site is as it was.\n' >&2
	exit 1
}

usage() {
	printf 'usage: %s [destination-directory]\n' "$0"
	printf '  default destination: %s\n' "$DEFAULT_DEST"
}

case "${1:-}" in
-h | --help)
	usage
	exit 0
	;;
esac
if [ "$#" -gt 1 ]; then
	usage >&2
	exit 2
fi

DEST=${1:-${SITE_DEST:-$DEFAULT_DEST}}
URL=${SITE_URL:-$DEFAULT_URL}

# ---- check the destination before touching anything -------------------------

case "$DEST" in
/*) ;;
*) die "the destination must be a full path starting with /: $DEST" ;;
esac
while [ "${DEST%/}" != "$DEST" ]; do
	DEST=${DEST%/}
done
[ -n "$DEST" ] || die "the destination cannot be /"

PARENT=$(dirname "$DEST")
PREVIOUS="$DEST.previous"

if [ -L "$DEST" ]; then
	die "$DEST is a symbolic link; point this script at the real directory"
fi
if [ -e "$DEST" ] && [ ! -d "$DEST" ]; then
	die "$DEST exists but is not a directory"
fi
# Safety net against a mistyped path: only ever replace an empty directory or
# one that already holds a website.
if [ -d "$DEST" ] && [ -n "$(ls -A "$DEST")" ] && [ ! -f "$DEST/index.html" ]; then
	die "$DEST has files in it but no index.html, so it does not look like the site; refusing to replace it"
fi

command -v tar >/dev/null 2>&1 || die "tar was not found"
if command -v fetch >/dev/null 2>&1; then
	DOWNLOADER=fetch
elif command -v curl >/dev/null 2>&1; then
	DOWNLOADER=curl
else
	die "neither fetch nor curl was found; one of them is needed to download the site"
fi

if [ ! -d "$PARENT" ]; then
	mkdir -p "$PARENT" || die "could not create $PARENT"
	say "created $PARENT"
fi
[ -w "$PARENT" ] || die "no permission to write in $PARENT (run this as root)"

# ---- temporary work area, removed again however the script ends -------------
# It lives next to the destination so that moving the new copy into place is a
# plain rename on the same filesystem.

TMP=
cleanup() {
	if [ -n "$TMP" ] && [ -d "$TMP" ]; then
		rm -rf "$TMP"
	fi
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

TMP=$(mktemp -d "$PARENT/.sync-site.XXXXXX") || die "could not create a temporary directory in $PARENT"
TARBALL="$TMP/site.tar.gz"
UNPACKED="$TMP/unpacked"

# ---- download ----------------------------------------------------------------

say "downloading $URL (with $DOWNLOADER)"
if [ "$DOWNLOADER" = fetch ]; then
	fetch -q -T 60 -o "$TARBALL" "$URL" || die "the download failed"
else
	curl -fsSL --connect-timeout 30 --max-time 300 -o "$TARBALL" "$URL" || die "the download failed"
fi
[ -s "$TARBALL" ] || die "the download is empty"

# ---- unpack and check ---------------------------------------------------------

mkdir "$UNPACKED"
tar -xzf "$TARBALL" -C "$UNPACKED" --no-same-owner --no-same-permissions ||
	die "the download could not be unpacked (not a valid .tar.gz?)"

# GitHub wraps everything in one top-level folder, e.g. "libreaxolotl.xyz-site".
set -- "$UNPACKED"/*
if [ "$#" -ne 1 ] || [ -L "$1" ] || [ ! -d "$1" ]; then
	die "expected exactly one top-level folder in the download, found something else"
fi
NEW=$1

[ -s "$NEW/index.html" ] || die "the download has no index.html, so it is not the built site"

# A built site is only folders and ordinary files. Refuse links and anything odd.
ODD=$(find "$NEW" ! -type f ! -type d | head -n 3)
[ -z "$ODD" ] || die "the download contains links or special files, for example: $ODD"

# Readable by the web server, writable only by the owner.
find "$NEW" -type d -exec chmod 755 {} +
find "$NEW" -type f -exec chmod 644 {} +

FILES=$(find "$NEW" -type f | wc -l | tr -d ' ')

# Best effort only: GitHub records the commit the tarball was made from in a
# comment at the start of the archive.
COMMIT=$(gzip -dc "$TARBALL" 2>/dev/null | dd bs=512 count=2 2>/dev/null |
	tr -cd '[:alnum:]=\n' | sed -n 's/.*comment=\([0-9a-f]\{40\}\).*/\1/p' | head -n 1) || COMMIT=
[ -n "$COMMIT" ] || COMMIT="unknown"

# ---- swap the new copy into place ---------------------------------------------

# From here on, do not let Ctrl-C or a dropped connection stop the script
# half-way through the swap.
trap '' HUP INT TERM

HAD_SITE=no
if [ -d "$DEST" ] && [ -z "$(ls -A "$DEST")" ]; then
	# An empty directory made in advance: nothing worth keeping.
	rmdir "$DEST" || die "could not remove the empty directory $DEST"
fi
if [ -d "$DEST" ]; then
	HAD_SITE=yes
	STASH=
	if [ -e "$PREVIOUS" ] || [ -L "$PREVIOUS" ]; then
		# Park the older rollback copy in the work area for now.
		STASH="$TMP/older-previous"
		mv "$PREVIOUS" "$STASH" || die "could not move the old $PREVIOUS out of the way"
	fi
	if ! mv "$DEST" "$PREVIOUS"; then
		[ -z "$STASH" ] || mv "$STASH" "$PREVIOUS" || :
		die "could not move the live site aside"
	fi
	if ! mv "$NEW" "$DEST"; then
		# Put everything back the way it was.
		if ! mv "$PREVIOUS" "$DEST"; then
			printf 'sync-site: ERROR: could not move the new copy into place, and could not put the\n' >&2
			printf 'sync-site: old one back. THE SITE IS DOWN. The old copy is in %s\n' "$PREVIOUS" >&2
			printf 'sync-site: To restore it by hand: mv %s %s\n' "$PREVIOUS" "$DEST" >&2
			exit 1
		fi
		[ -z "$STASH" ] || mv "$STASH" "$PREVIOUS" || :
		die "could not move the new copy into place"
	fi
else
	mv "$NEW" "$DEST" || die "could not move the new copy into place"
fi

# ---- report --------------------------------------------------------------------

say "done."
say "  live site:     $DEST ($FILES files)"
say "  built commit:  $COMMIT (on the site branch)"
if [ "$HAD_SITE" = yes ]; then
	say "  previous copy: $PREVIOUS"
	say "  to roll back:  mv $DEST $DEST.bad && mv $PREVIOUS $DEST"
else
	say "  previous copy: none (this was the first install)"
fi
