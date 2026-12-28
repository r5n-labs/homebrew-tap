# r5n-labs Homebrew Tap

Homebrew packages for r5n-labs projects.

| Package | What it is | Install | Platforms |
| --- | --- | --- | --- |
| [waoch](https://waoch.com) | Self-custody crypto wallet for the terminal | `brew install r5n-labs/tap/waoch` | macOS and Linux, arm64 and x64 |
| [invoicy](https://r5n.dev) | Local-first invoicing for Polish sole proprietors | `brew install --cask r5n-labs/tap/invoicy` | macOS 13 or later, arm64 |

`waoch` is a command-line program, so it is a formula. Invoicy is a desktop app,
so it is a cask. The full name adds the tap and trusts only that package; there
is no need to run `brew tap` first.

## After installing

- **waoch:** run `waoch`. Its first start offers to run the daemon with
  `brew services`.
- **invoicy:** open Invoicy from Applications. Without Homebrew, use the
  [signed installer](https://releases.r5n.dev/invoicy/Invoicy-macos-arm64.dmg),
  which updates itself.

## Updating

```bash
brew update
brew upgrade waoch
brew services restart waoch   # the app and its daemon must run the same version
brew upgrade --cask invoicy
```

## Maintenance

Each project's release pipeline writes its own file in `Formula/` or `Casks/`.
Change the generator in that project, not the file here: the next release
overwrites it.

[`ci.yml`](.github/workflows/ci.yml) is the only workflow. It lints the whole
tap, then installs and tests each changed package on every platform it supports.
A new package needs no workflow of its own, only downloads under
`https://releases.r5n.dev/<package>/` with a SHA-256 pin.
