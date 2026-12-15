#!/usr/bin/env bash
# project-noplay: builds and runs it, in release unless told otherwise. Windows: run.ps1.
#
#   ./run.sh                   build, then watch it live
#   ./run.sh --pseudo Halo     the organism of that name
#   ./run.sh --web             in the browser
#   ./run.sh --test --jobs 1   the tests, one at a time
#
# Options, the same in every Joko Games project:
#   --release       the release build (the default)
#   --debug         the debug build: quicker to rebuild
#   --test run the tests and stop (debug build unless --release is given); the rest of the
#                   line goes to cargo test: ./run.sh --test some_name
#   --check         run the checks of the CI, format and clippy, and stop
#   --build         build and stop
#   --skip-build    use what is already built
#   --web           the browser version, served on http://localhost:8000/
#   --no-open       with --web: do not open the browser
#   --jobs N        build and test with N jobs at most, to spare the machine
#   --help          this text
#
# Anything else goes to the program.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

release=true
profile_given=false
test=false
check=false
build_only=false
skip_build=false
web=false
open=true
jobs=
rest=()

die() { echo "error: $*" >&2; exit 1; }
say() { printf '\033[36m==> %s\033[0m\n' "$*"; }
number() { [[ "${2-}" =~ ^[1-9][0-9]*$ ]] || die "$1 needs a number"; }

while (($#)); do
    case "$1" in
        --release) release=true; profile_given=true ;;
        --debug) release=false; profile_given=true ;;
        --test) test=true ;;
        --check) check=true ;;
        --build) build_only=true ;;
        --skip-build) skip_build=true ;;
        --web) web=true ;;
        --no-open) open=false ;;
        --jobs) number "$@"; jobs=$2; shift ;;
        -h | --help) awk 'NR > 1 { if (!/^#/) exit; sub(/^# ?/, ""); print }' "$(basename "${BASH_SOURCE[0]}")"; exit 0 ;;
        *) rest+=("$1") ;;
    esac
    shift
done

if [[ -n "$jobs" ]]; then export CARGO_BUILD_JOBS=$jobs RUST_TEST_THREADS=$jobs; fi

run_cargo() { say "cargo $*"; cargo "$@"; }

started=()
cleanup() {
    for pid in ${started[@]+"${started[@]}"}; do
        kill "$pid" 2>/dev/null || true
    done
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# bash's own /dev/tcp: no ss or nc needed.
listening() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }

wait_listening() { # pid, port, what
    local deadline=$((SECONDS + 20))
    until listening "$2"; do
        kill -0 "$1" 2>/dev/null || die "$3 stopped at once"
        ((SECONDS < deadline)) || die "$3 never listened on port $2"
        sleep 0.15
    done
}

# The odd expansions, here and below, keep bash 3 (macOS) quiet about empty arrays under set -u.
profile=debug
release_arg=()
if $release; then profile=release; release_arg=(--release); fi
exe=target/$profile/project-noplay

if $check || $test; then
    if $check; then
        run_cargo fmt --check
        run_cargo clippy --all-targets -- -D warnings
    fi
    if $test; then
        if ! $profile_given; then release_arg=(); fi
        run_cargo test ${release_arg[@]+"${release_arg[@]}"} ${rest[@]+"${rest[@]}"}
    fi
    exit 0
fi

if $web; then
    web_profile=dev
    web_dir=debug
    if $release; then web_profile=web; web_dir=web; fi
    site=target/run-web
    if ! $skip_build; then
        # wasm-bindgen must be the exact version of the crate.
        version=$(grep -A1 '^name = "wasm-bindgen"' Cargo.lock | sed -n 's/^version = "\([^"]*\)".*/\1/p')
        installed=$(wasm-bindgen --version 2>/dev/null | awk '{print $2}' || true)
        [[ "$installed" == "$version" ]] ||
            die "wasm-bindgen $version is needed: cargo install wasm-bindgen-cli --version $version --locked"
        run_cargo build --profile "$web_profile" --target wasm32-unknown-unknown
        rm -rf "$site"
        mkdir -p "$site"
        cp -r web/. "$site/"
        # The site's shared script only exists on jokogames.com.
        sed 's|"/shared/|"https://jokogames.com/shared/|g' web/index.html >"$site/index.html"
        wasm-bindgen --target web --no-typescript --out-dir "$site" --out-name project-noplay \
            "target/wasm32-unknown-unknown/$web_dir/project-noplay.wasm"
    fi
    if $build_only; then exit 0; fi
    [[ -f "$site/index.html" ]] || die "$site is missing: run without --skip-build"
    if listening 8000; then die 'port 8000 is already taken'; fi
    python=$(command -v python3 || command -v python) || die 'Python is needed to serve the page'

    url=http://localhost:8000/
    "$python" -m http.server 8000 --bind 127.0.0.1 --directory "$site" &
    pages=$!
    started+=("$pages")
    wait_listening "$pages" 8000 'the web server'
    say "$url (Ctrl+C to stop)"
    if $open; then
        for opener in xdg-open open; do
            if command -v "$opener" >/dev/null; then "$opener" "$url" >/dev/null 2>&1 || true; break; fi
        done
    fi
    wait "$pages"
    exit 0
fi

if ! $skip_build; then
    run_cargo build ${release_arg[@]+"${release_arg[@]}"}
fi
if $build_only; then exit 0; fi

[[ -x "$exe" ]] || die "$exe is missing: run without --skip-build"

say "running $exe"
"$exe" ${rest[@]+"${rest[@]}"}
