#!/usr/bin/env bash
# Builds the site into target/deploy/web: the landing page (site/index.html) at its root and the
# game (web/, the JavaScript bindings and the module) in play/. Needs the wasm32-unknown-unknown
# target and wasm-bindgen at the version of Cargo.lock; wasm-opt, when there is one, shrinks the
# module.
#
#   ./deploy/build-web.sh            the web profile, built for size (what goes online)
#   ./deploy/build-web.sh --dev      a quick unoptimized build, to try something
set -euo pipefail
cd "$(dirname "$0")/.."

NAME=noplay
profile=web
[[ "${1:-}" == "--dev" ]] && profile=dev

have() { command -v "$1" >/dev/null; }
version=$(grep -A1 '^name = "wasm-bindgen"$' Cargo.lock | sed -n 's/^version = "\(.*\)"$/\1/p')
have wasm-bindgen || { echo "wasm-bindgen is missing: cargo install wasm-bindgen-cli --version $version --locked" >&2; exit 1; }
installed=$(wasm-bindgen --version | awk '{print $NF}')
[[ "$installed" == "$version" ]] || { echo "wasm-bindgen $installed does not match $version in Cargo.lock" >&2; exit 1; }

cargo build --locked --profile "$profile" --target wasm32-unknown-unknown
out_dir=$profile; [[ "$profile" == dev ]] && out_dir=debug

site=target/deploy/web
stage=$site/play
rm -rf "$site"
mkdir -p "$stage"
crate_version=$(sed -n 's/^version = "\(.*\)"$/\1/p' Cargo.toml | head -n 1)
sed "s|__VERSION__|$crate_version|g" site/index.html > "$site/index.html"
cp -r web/. "$stage/"
wasm-bindgen --target web --no-typescript --out-dir "$stage" --out-name "$NAME" \
    "target/wasm32-unknown-unknown/$out_dir/$NAME.wasm"

module="$stage/${NAME}_bg.wasm"
if [[ "$profile" == web ]] && have wasm-opt; then
    wasm-opt -Oz --strip-debug --strip-producers --enable-bulk-memory --enable-sign-ext --enable-nontrapping-float-to-int \
        --enable-mutable-globals --enable-reference-types --enable-multivalue \
        "$module" -o "$module.opt" && mv -f "$module.opt" "$module"
fi
echo "built: $stage ($(du -h "$module" | cut -f1) module)"
