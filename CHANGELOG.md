# Changelog

All notable changes to this project will be documented in this file, following the [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) format.

## [Unreleased]

### Added

- PowerShell profile that loads bookmark configuration and command helpers, and initializes Oh My Posh.
- `helpme` to list commands, `goto` for directory bookmarks, and `sshto` for SSH bookmarks with optional ports.
- `nvmuse` to switch Node versions based on the current directory's `.nvmrc`.
- `mountme` to mount and unmount bookmarked network shares.
- Example bookmark configuration and a gitignore rule for the local private `bookmarks.json`.
- Project setup and usage documentation.
- `-List -v` for `goto`, `sshto`, and `mountme` to show bookmark details.
- Interactive `-Add` and `-Remove <Alias>` for `goto`, `sshto`, and `mountme` to update the saved bookmark configuration.
- `mountme -Active` to list the currently active network share mappings via `net use`.
- `sshto` ProxyJump support: bookmarks can list one or more jump servers (`jump@s1[:port]|user@s2[:port]`), and `sshto -Add` prompts for them.
- `sshto` local tunnel bookmarks, with optional ProxyJump, loopback-only listening, and a startup message showing endpoints and how to stop the tunnel.

### Changed

- Renamed the repository entry point to `pwsh-profile.ps1`. Update any `$PROFILE` line that dot-sources the old filename.
- `mountme -List -v` now shows usernames and unmasked passwords. Use `mountme -List` to list aliases without displaying credentials.

### Fixed

- `goto`, `sshto`, and `mountme` now show a one-line warning for unknown `-Remove` aliases instead of an internal script location.
- Error messages for `goto`, `sshto`, and `mountme` now suggest `-List` instead of the invalid `--list` / `-list`.
