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
- `-List -v` for `goto`, `sshto`, and `mountme` to show bookmark destinations without exposing network share credentials.

### Changed

- Renamed the repository entry point to `pwsh-profile.ps1`. Update any `$PROFILE` line that dot-sources the old filename.
