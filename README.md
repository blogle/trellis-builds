# trellis-builds

Binary supply chain for [pwilkin/trellis.cpp](https://github.com/pwilkin/trellis.cpp).
This repository is a **builder, not a fork**: it fetches an upstream commit SHA
verbatim and publishes the resulting runtime as a GitHub Release. Upstream
publishes source only for the current main line; its prebuilt releases lag
behind the routes consumers need.

Upstream is MIT licensed; built binaries carry the upstream copyright.

## How it works

- A daily scheduled workflow resolves upstream `main` HEAD (or an explicitly
  dispatched ref), and builds `trellis-server` plus its `libggml` and `libgomp`
  dependencies when no release exists for that commit yet.
- Each build is published as release tag `upstream-<full commit SHA>` with:
  - `trellis-server-linux-x64-cuda12.tar.gz` — extraction-only runtime
  - `SHA256SUMS` — digest of the tarball
  - `build.json` — upstream URL, commit, build metadata

Releases are immutable per upstream commit: re-running the workflow for an
existing tag is a no-op.

## Consumption

`blogle/dotfiles` pins one release tag plus the tarball's SHA-256 in the TRELLIS
deployment (`addrspace/apps/ai/trellis.yaml`). Its init container downloads the
pinned asset, verifies the digest, and installs it onto the TRELLIS data volume;
the stock NVIDIA CUDA container runs it. Upgrades are deliberate pin bumps in
dotfiles — upstream HEAD never reaches a deployment automatically.

## Manual builds

Actions → `build` → Run workflow → optionally enter an upstream commit SHA.
Note: the CUDA build takes a while on hosted runners.
