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
- `SshServerBookmarks`: SSH targets such as `user@host` or `user@host:port`. To connect through ProxyJump servers, list them first, in connection order, separated by `|`: `jump1@s1[:port]|jump2@s2[:port]|user@host[:port]` runs `ssh -J jump1@s1,jump2@s2 user@host`. For a local tunnel, append ` => local_port:remote_host:remote_port` to the SSH target; the final SSH server must be able to reach the remote host and port. Existing SSH bookmarks without this suffix still open a shell.
- `NetworkShareBookmarks`: values in the form `drive:|network_path|username|password`. The example uses `*` as the password so `net use` prompts for it.

If `bookmarks.json` is missing, the bookmark lists start empty. Invalid configuration produces warnings, and invalid sections or entries are ignored. Avoid storing plaintext passwords; if used, they are kept in the local JSON and passed to `net use`.

## Usage

Run `helpme` to list the available commands. Each command below supports `-Help`; the bookmark-based commands also support `-List`.

| Command | Description | Example |
| --- | --- | --- |
| `goto` | Change to a bookmarked directory. | `goto projects` |
| `sshto` | Connect to a bookmarked SSH target or open a local tunnel. | `sshto dev` / `sshto service` |
| `nvmuse` | Compare the current Node version with the first line of `.nvmrc` in the current directory and run `nvm use` if needed. | `nvmuse` |
| `mountme` | Mount a bookmarked network share, remove its drive mapping with `-Umount`, or list active mappings with `-Active` (runs `net use`). | `mountme team` / `mountme team -Umount` / `mountme -Active` |

Use `-List` on its own to show bookmark names only, or add `-v` to show destinations:

- `goto -List -v` shows folder paths.
- `sshto -List -v` shows `user@host` without the SSH port, followed by `via <jump servers>` when the bookmark uses ProxyJump and the local and remote endpoints for a tunnel.
- `mountme -List -v` shows drive letters, remote paths, usernames, and saved passwords in plain text. Use `mountme -List` in shared or recorded sessions.

Use `-Add` to create a bookmark interactively or `-Remove <Alias>` to delete one:

| Command | `-Add` prompts | Remove example |
| --- | --- | --- |
| `goto -Add` | Alias and folder path | `goto -Remove projects` |
| `sshto -Add` | Alias, SSH username, hostname, optional port, optional jump servers (leave the username blank to finish), and an optional local tunnel | `sshto -Remove dev` |
| `mountme -Add` | Alias, drive letter, UNC path, username, and password (hidden while typing) | `mountme -Remove team` |

Changes are saved to `bookmarks.json` and take effect in the current session. `-Add` won't overwrite an existing alias in the same command's bookmarks. Leaving the mount password blank saves `*`, which tells `net use` to prompt when mounting. `mountme -Remove` only deletes the bookmark; use `mountme <Alias> -Umount` before removing it if you also want to disconnect the drive.

### SSH tunnels

To create a tunnel bookmark, run `sshto -Add`, enter the SSH server and any jump servers, then enter a forward such as `8080:service.internal.example.com:80` at the local tunnel prompt. Leave the prompt blank to create a regular SSH bookmark. Alternatively, add a value such as this to `SshServerBookmarks`:

```json
"service": "user@dev.example.com:2222 => 8080:service.internal.example.com:80"
```

Run `sshto service` and connect your local client to `127.0.0.1:8080`. SSH forwards connections to `service.internal.example.com:80` from the final SSH server. Both ports must be between 1 and 65535; enclose an IPv6 remote address in brackets, for example `8080:[2001:db8::42]:80`. ProxyJump can be used in the same bookmark before the tunnel suffix.

The tunnel listens only on IPv4 loopback, runs in the foreground without a remote shell, and stops when you press Ctrl+C. The startup message shows the bookmark, endpoints, SSH server, and stop instruction; it appears before SSH connects and does not confirm the tunnel is ready. SSH reports a failure if it cannot establish the local listener. `sshto -Remove` deletes the saved bookmark but does not stop a running tunnel.

Use `sshto -Help` for command-specific help. The bookmark names above correspond to `bookmarks.example.json`.

## License

No license has been specified yet.
