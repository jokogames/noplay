#!/usr/bin/env bash
# Builds the web version and puts it online from a Linux or macOS machine, doing what the CI
# workflow's Deploy job does. The machine is always named, never written here.
#
#   ./deploy/deploy.sh --server root@host               build, upload, set up if needed, install
#   ./deploy/deploy.sh --server root@host --skip-build  upload what was built last time
#   ./deploy/deploy.sh --key ~/.ssh/other ...           another SSH key (default ~/.ssh/id_ed25519)
set -euo pipefail
cd "$(dirname "$0")/.."

# The machine keeps the game under the name it was set up with, which its old address still has.
NAME=project-noplay
server=
key="$HOME/.ssh/id_ed25519"
skip_build=false
while (($#)); do
    case "$1" in
        --server) shift; server="$1" ;;
        --key) shift; key="$1" ;;
        --skip-build) skip_build=true ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done
[[ -n "$server" ]] || { echo "the machine is needed: --server root@host" >&2; exit 2; }

$skip_build || ./deploy/build-web.sh
[[ -f target/deploy/web/play/index.html ]] || { echo "nothing built: run without --skip-build" >&2; exit 1; }
cp deploy/setup.sh deploy/install.sh target/deploy/
tar -czf target/deploy.tar.gz -C target/deploy .

archive=/tmp/$NAME-deploy.tar.gz
scp -i "$key" -o BatchMode=yes target/deploy.tar.gz "$server:$archive"
ssh -i "$key" -o BatchMode=yes "$server" "set -e; rm -rf /tmp/$NAME-deploy; mkdir -p /tmp/$NAME-deploy; tar -xzf $archive -C /tmp/$NAME-deploy; cd /tmp/$NAME-deploy; sh setup.sh; sh install.sh; rm -rf /tmp/$NAME-deploy $archive"

host="${server##*@}"
url="https://$host/noplay/"
page=$(curl -s -o /dev/null -w '%{http_code}' "$url")
module=$(curl -s -I -o /dev/null -w '%{http_code} (%{content_type})' "${url}play/noplay_bg.wasm")
echo "page $page, module $module"
[[ "$page" == 200 && "$module" == 200* ]] || { echo "the page or its module did not answer 200" >&2; exit 1; }
old=$(curl -s -o /dev/null -w '%{http_code} %{redirect_url}' "https://$host/$NAME/play/")
echo "old address: $old"
[[ "$old" == "301 ${url}play/" ]] || { echo "/$NAME/play/ does not redirect to ${url}play/" >&2; exit 1; }
echo "live at $url"
