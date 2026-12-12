# r5n-labs Homebrew Tap

Homebrew formulae for r5n-labs projects.

## Installation

```bash
brew tap r5n-labs/tap
```

## Available

### waoch

A self-custody crypto wallet for the terminal ([waoch.com](https://waoch.com)).

```bash
brew install r5n-labs/tap/waoch
waoch
```

The first start of `waoch` offers to run its daemon with `brew services`.
After an upgrade, restart it with `brew services restart waoch`.

| Platform | Architecture |
|----------|-------------|
| macOS | arm64, x64 |
| Linux | arm64, x64 |

### invoicy

```bash
brew install --cask r5n-labs/tap/invoicy
```

| Platform | Architecture |
|----------|-------------|
| macOS | arm64 |

The signed macOS arm64 installer is also available as a [direct download](https://releases.r5n.dev/invoicy/Invoicy-macos-arm64.dmg).

## Updating

```bash
brew update
brew upgrade
```
