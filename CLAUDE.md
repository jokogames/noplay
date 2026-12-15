# CLAUDE.md

noplay: a contemplative 2D game (Rust, Bevy 0.19, web build only for now), served at
`/noplay/play/` of the maintainer's machine, under a landing page at `/noplay/`
(`site/index.html`). README.md (in French, like the user) says what it
is, how to build and how it is deployed; keep it up to date with every change. The user writes in
French: answer in French.

- No machine address in the repository: the CI workflow's Deploy job reads `vars.DEPLOY_HOST`.
- Check with `cargo build --target wasm32-unknown-unknown` (the container has no X11/Wayland
  libraries for a native build), and look at the web build in headless Chromium.
- Defaults to noplay: the organism lives on its own; play is a switch.
