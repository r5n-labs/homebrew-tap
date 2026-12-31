# r5n-labs Homebrew Tap

Homebrew packages for r5n-labs projects.

| Package | What it is | Install | Platforms |
| --- | --- | --- | --- |
| [waoch](https://waoch.com) | Self-custody crypto wallet for the terminal | `brew install r5n-labs/tap/waoch` | macOS, arm64 |
| [invoicy](https://r5n.dev) | Local-first invoicing for Polish sole proprietors | `brew install --cask r5n-labs/tap/invoicy` | macOS 13 or later, arm64 |
| [hestia](https://r5n.dev/hestia/) | Cleaner and resource monitor for developers, an alpha without any warranty | `brew install --cask r5n-labs/tap/hestia` | macOS 15 or later, arm64 |

`waoch` is a command-line program, so it is a formula. Invoicy is a desktop app,
so it is a cask. The full name adds the tap and trusts only that package; there
is no need to run `brew tap` first.

## After installing

- **waoch:** run `waoch`. It starts its daemon and stops it when you quit. To
  keep the daemon running, also after you log in again, use
  `brew services start waoch`.
- **invoicy:** open Invoicy from Applications. Without Homebrew, use the
  [signed installer](https://releases.r5n.dev/invoicy/Invoicy-macos-arm64.dmg),
  which updates itself.
- **hestia:** open Hestia from Applications. It sits in the menu bar and has no
  icon in the Dock. Without Homebrew, use the
  [signed image](https://releases.r5n.dev/hestia/Hestia-macos-arm64.dmg). If you
  have that copy already, quit Hestia and move it to the Trash before you install
  with Homebrew. If brew says after an upgrade that Hestia did not quit, quit it
  yourself and open it again. If "Open at login" is on, switch it off and on once
  after each upgrade. Don't go back to an older alpha afterwards: it can't write
  to the newer database, and does nothing by itself.

  Before `brew uninstall --cask hestia`, run `hestia login off`: once Hestia is
  gone, it can't take itself out of the login items any more. Settings and
  archives stay. `--zap` moves them to the Trash too, and with them the archives
  of unsaved work from worktrees that Hestia removed. Bring back first what you
  still need: `hestia history` lists what was removed, and `hestia undo <ID>`
  brings each one back. Problems go to [hestia@r5n.dev](mailto:hestia@r5n.dev).

## Updating

```bash
brew update
brew upgrade waoch
brew upgrade --cask invoicy
brew upgrade --cask hestia
```

If you keep waoch's daemon running with `brew services`, run
`brew services restart waoch` after each upgrade: the app and its daemon must
run the same version.

## Maintenance

Each project's release pipeline writes its own file in `Formula/` or `Casks/`.
Change the generator in that project, not the file here: the next release
overwrites it.

[`ci.yml`](.github/workflows/ci.yml) is the only workflow. It lints the whole
tap, then installs and tests each changed package on every platform it supports.
A cask is also upgraded from the version before while its app runs, as long as
that version can still be downloaded. A new package needs no workflow of its own,
only downloads under `https://releases.r5n.dev/<package>/` with a SHA-256 pin. The
cask of an app that is to make way for its update needs `uninstall quit:` with the
app's bundle ID: without it the old version runs on until somebody quits it.
