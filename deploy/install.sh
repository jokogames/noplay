#!/bin/sh
# Installs a new build of No Play on a machine setup.sh has prepared. Runs as root, from the
# directory the archive was unpacked into. It replaces the web directory and nothing else: built
# beside the old one and swapped in, so nobody loading the page meanwhile gets half a module.
set -eu

NAME=project-noplay
WEB_DIR=/var/www/html/noplay
# The old address: emptied (the pages moved), kept so its redirect works (setup.sh).
OLD_DIR=/var/www/html/$NAME

[ -d "$WEB_DIR" ] || { echo "error: there is no $WEB_DIR: run setup.sh first" >&2; exit 1; }

echo "==> installing the web client"
rm -rf "$WEB_DIR.new" "$WEB_DIR.old"
cp -r web "$WEB_DIR.new"
chown -R root:root "$WEB_DIR.new"
chmod -R a+rX "$WEB_DIR.new"
mv "$WEB_DIR" "$WEB_DIR.old"
mv "$WEB_DIR.new" "$WEB_DIR"
rm -rf "$WEB_DIR.old"
if [ -d "$OLD_DIR" ] && [ -n "$(ls -A "$OLD_DIR")" ]; then
    echo "==> emptying the old $OLD_DIR"
    find "$OLD_DIR" -mindepth 1 -delete
fi
echo "==> done"
