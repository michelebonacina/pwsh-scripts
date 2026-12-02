# pwsh-scripts

A personal Windows PowerShell profile with helpers for directory bookmarks, SSH connections, Node version switching, and network shares.

## Requirements

- PowerShell 7 or Windows PowerShell 5.1.
- [Oh My Posh](https://ohmyposh.dev/) for profile initialization. The profile currently references `C:\Users\miche\.cinnatheme.omp.json`; update that path in `pwsh-profile.ps1` to use your theme.
- The tools needed by the commands you use: `ssh` for `sshto`, `node` and `nvm` for `nvmuse`, and Windows `net use` for `mountme`.

## Setup

1. Keep `pwsh-profile.ps1`, `Load-Bookmarks.ps1`, and the `commands/` directory together.
2. To set up bookmarks by hand, copy `bookmarks.example.json` to `bookmarks.json` in the same directory, then edit the copy with your own values:
   ```powershell
   Copy-Item .\bookmarks.example.json .\bookmarks.json
   ```
   Run this command from the repository root. You can skip this step if you prefer to create bookmarks with `-Add`. `bookmarks.json` is gitignored; keep credentials and other private values out of tracked files.
3. Configure the Oh My Posh theme path mentioned above.
4. Load the profile in your current session, replacing the path with the location of this repository:
   ```powershell
   . "C:\path\to\pwsh-scripts\pwsh-profile.ps1"
   ```
   To load it in future sessions, add that dot-source command to your PowerShell `$PROFILE` file. If `$PROFILE` already loads this repository's `Microsoft.PowerShell_profile.ps1`, update the path in that line to `pwsh-profile.ps1`; don't rename `$PROFILE` itself.

## Bookmarks

The example configuration defines three JSON objects whose keys are bookmark names:

- `PathBookmarks`: directory paths, for example `"projects": "C:\\Projects"`.
- `SshServerBookmarks`: SSH targets such as `user@host` or `user@host:port`. To connect through ProxyJump servers, list them first, in connection order, separated by `|`: `jump1@s1[:port]|jump2@s2[:port]|user@host[:port]` runs `ssh -J jump1@s1,jump2@s2 user@host`.
- `NetworkShareBookmarks`: values in the form `drive:|network_path|username|password`. The example uses `*` as the password so `net use` prompts for it.

If `bookmarks.json` is missing, the bookmark lists start empty. Invalid configuration produces warnings, and invalid sections or entries are ignored. Avoid storing plaintext passwords; if used, they are kept in the local JSON and passed to `net use`.

## Usage

Run `helpme` to list the available commands. Each command below supports `-Help`; the bookmark-based commands also support `-List`.

| Command | Description | Example |
| --- | --- | --- |
| `goto` | Change to a bookmarked directory. | `goto projects` |
| `sshto` | Connect to a bookmarked SSH target. | `sshto dev` |
| `nvmuse` | Compare the current Node version with the first line of `.nvmrc` in the current directory and run `nvm use` if needed. | `nvmuse` |
| `mountme` | Mount a bookmarked network share, remove its drive mapping with `-Umount`, or list active mappings with `-Active` (runs `net use`). | `mountme team` / `mountme team -Umount` / `mountme -Active` |

Use `-List` on its own to show bookmark names only, or add `-v` to show destinations:

- `goto -List -v` shows folder paths.
- `sshto -List -v` shows `user@host` without the port, followed by `via <jump servers>` when the bookmark uses ProxyJump.
- `mountme -List -v` shows drive letters, remote paths, usernames, and saved passwords in plain text. Use `mountme -List` in shared or recorded sessions.

Use `-Add` to create a bookmark interactively or `-Remove <Alias>` to delete one:

| Command | `-Add` prompts | Remove example |
| --- | --- | --- |
| `goto -Add` | Alias and folder path | `goto -Remove projects` |
| `sshto -Add` | Alias, SSH username, hostname, and optional port, then optional jump servers (leave the username blank to finish) | `sshto -Remove dev` |
| `mountme -Add` | Alias, drive letter, UNC path, username, and password (hidden while typing) | `mountme -Remove team` |

Changes are saved to `bookmarks.json` and take effect in the current session. `-Add` won't overwrite an existing alias in the same command's bookmarks. Leaving the mount password blank saves `*`, which tells `net use` to prompt when mounting. `mountme -Remove` only deletes the bookmark; use `mountme <Alias> -Umount` before removing it if you also want to disconnect the drive.

Use `sshto -Help` for command-specific help. The bookmark names above correspond to `bookmarks.example.json`.

## License

No license has been specified yet.
