#!/bin/sh
# Sets the machine up for No Play, once: run as root by the CI workflow's Deploy job (or
# deploy/deploy.sh) just before install.sh, from the unpacked archive. Once the machine is set up
# it says so and does nothing.
#
# The game is static files only (no game server): this makes the web directory and
# /etc/apache2/project-noplay.conf, which serves it at /noplay/ and redirects the old address
# /project-noplay/ there, and includes that file in the TLS virtual host before the other sites' own
# proxies, whose `ProxyPass /` would otherwise take it. The old web directory stays, empty, so the
# site's Rails app (which takes every path without a folder there) leaves the redirect to Apache. The Apache step is checked with `apache2ctl configtest` and put back as it
# was if it fails, since it is the one step that could take the other sites of the machine down.
# It touches nothing else: not TLS, not the other sites, not the system's packages.
set -eu

NAME=project-noplay
SLUG=noplay
WEB_DIR=/var/www/html/$SLUG
OLD_DIR=/var/www/html/$NAME
CONF=/etc/apache2/$NAME.conf
STAMP=$(date +%Y%m%d-%H%M%S)

say() { echo "==> $1"; }
die() { echo "error: $1" >&2; exit 1; }

VHOST=$(apache2ctl -S 2>/dev/null | sed -n 's/^\*:443 .*(\(.*\):[0-9]*)$/\1/p' | head -1)
[ -n "$VHOST" ] || die "no TLS virtual host (*:443) found; the certificate is the maintainer's to make"
VHOST=$(readlink -f "$VHOST")

if [ -d "$WEB_DIR" ] && [ -d "$OLD_DIR" ] && [ -f "$CONF" ] && grep -qF "Alias /$SLUG " "$CONF" \
    && grep -qF "Include $CONF" "$VHOST"; then
    say "the machine is already set up for $NAME"
    exit 0
fi

say "the web directory"
mkdir -p "$WEB_DIR" "$OLD_DIR"

say "the Apache configuration"
cat > "$CONF" <<CONF
# $NAME: static pages at /$SLUG/, the old /$NAME/ redirecting there (deploy/setup.sh). Included
# from the :443 virtual host before the other sites' own proxies.
ProxyPass /$SLUG !
ProxyPass /$NAME !
Alias /$SLUG $WEB_DIR
RedirectMatch permanent "^/$NAME(/.*)?\$" "/$SLUG\$1"
<Directory "$WEB_DIR">
	Options -Indexes
	AllowOverride None
	Require all granted
	AddType application/wasm .wasm
	# The module keeps its name from one version to the next: browsers ask whether it changed.
	<IfModule mod_headers.c>
		Header set Cache-Control "no-cache"
	</IfModule>
	<IfModule mod_deflate.c>
		AddOutputFilterByType DEFLATE application/wasm text/javascript application/javascript text/html
	</IfModule>
</Directory>
CONF

if ! grep -qF "Include $CONF" "$VHOST"; then
    cp -p "$VHOST" "$VHOST.before-$NAME.$STAMP"
    # Before the first other game's Include or the first ProxyPass, whichever comes first, so the
    # site's own `ProxyPass /` never sees /project-noplay; else just before the virtual host ends.
    line=$(grep -nE '^[[:space:]]*(Include /etc/apache2/[^ ]+\.conf|ProxyPass)' "$VHOST" | head -1 | cut -d: -f1)
    [ -n "$line" ] || line=$(grep -n '</VirtualHost>' "$VHOST" | head -1 | cut -d: -f1)
    [ -n "$line" ] || die "cannot tell where to include $CONF in $VHOST"
    sed -i "${line}i\\	Include $CONF" "$VHOST"
fi

a2enmod -q alias proxy >/dev/null
a2enmod -q headers deflate >/dev/null 2>&1 || true
if ! apache2ctl configtest; then
    echo "error: the Apache configuration does not check out; putting it back as it was" >&2
    [ -f "$VHOST.before-$NAME.$STAMP" ] && mv -f "$VHOST.before-$NAME.$STAMP" "$VHOST"
    rm -f "$CONF"
    exit 1
fi
systemctl reload apache2

say "set up: $NAME served at /$SLUG/"
