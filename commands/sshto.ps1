# connect to specified ssh server, using speified alias
function sshto {
    [CmdletBinding()]
    param(
        [string]$Name,
		[switch]$Help,
        [switch]$List,
        [Alias('v')]
        [switch]$ShowDestination
    )

    if ($Help) {
		Write-Host ""
		Write-Host "Connecto to given ssh server" -ForegroundColor Green
        Write-Host @"
Usage: sshto [<Name>] [-List [-v]] [-Help]

  <Name>     Connect to server (e.g., 'sshto goofy')
  -List      List all servers
  -v         Show SSH destinations as user@host, without ports (requires -List)
  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    if ($ShowDestination -and -not $List) {
        Write-Error '-v requires -List.'
        return
    }

    if ($List) {
        Write-Host "Available SSH servers:" -ForegroundColor Green
        $Global:SshServerBookmarks.Keys | Sort-Object | ForEach-Object {
            $line = "  $_"
            if ($ShowDestination) {
                $destination = $Global:SshServerBookmarks[$_] -replace ':\d+$', ''
                $line += " -> $destination"
            }
            Write-Host $line -ForegroundColor Cyan
        }
		Write-Host ""
        return
    }

    if (-not $Name) {
        Write-Error "Specify a server name (e.g., 'sshto goofy') or use 'sshto -list'."
		Write-Host ""
        return
    }

	if ($Global:SshServerBookmarks.ContainsKey($Name)) {
		$target = $Global:SshServerBookmarks[$Name]
		$portArg = @()

		if ($target -match '^(.+):(\d+)$') {
			# Matches user@host:port → split and add -p
			$hostPort = $matches[1]
			$port = $matches[2]
			$portArg = @('-p', $port)
			ssh @portArg $hostPort
		}
		else {
			# Standard user@host
			ssh $target
		}
	}
    else {
        Write-Error "No SSH server named '$Name'. Run 'sshto -list' for available servers."
		Write-Host ""
    }
}
