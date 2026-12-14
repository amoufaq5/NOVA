# Homebrew packaging

The canonical Homebrew formula for Nova lives at:

```
tools/Formula/nova.rb
```

This directory holds packaging-side helpers that complement the
formula:

- `bump-formula.sh` — non-interactive equivalent of
  `brew bump-formula-pr`. Runs from CI after `release.yml` finishes,
  checks every tarball uploaded to the release against the release's
  `SHA256SUMS`, writes the hashes into the formula, and (with
  `PUSH_TAP=1`) opens a PR against the `amoufaq5/homebrew-nova` tap.

> **The tap repository `github.com/amoufaq5/homebrew-nova` does not exist
> yet.** Create it (public, with the formula at `Formula/nova.rb`) before
> `brew tap` or `PUSH_TAP=1` can work. There are also no GitHub releases
> of `amoufaq5/NOVA` yet; the formula's URLs resolve once `v0.1.0` is
> tagged and `release.yml` has published it.

## End-user install

```bash
# Requires the amoufaq5/homebrew-nova tap repository (not created yet).
brew tap amoufaq5/nova https://github.com/amoufaq5/homebrew-nova
brew install nova
nova --version
```

## Maintainer flow

After a `vX.Y.Z` release has been published:

```bash
# Option A: brew built-in helper (recommended on a Mac).
brew bump-formula-pr nova \
  --url=https://github.com/amoufaq5/NOVA/releases/download/vX.Y.Z/nova-macos-x86_64.tar.gz

# Option B: this script (works on Linux + macOS, requires GH_TOKEN).
VERSION=X.Y.Z packaging/homebrew/bump-formula.sh
```

See `tools/RELEASE.md` for the end-to-end release walkthrough and
`tools/Formula/nova.rb` for the formula itself.
