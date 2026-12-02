# connect to specified ssh server, using specified alias
function sshto {
    [CmdletBinding(DefaultParameterSetName = 'Use')]
    param(
        [Parameter(ParameterSetName = 'Use', Position = 0)]
        [string]$Name,
        [switch]$Help,
        [Parameter(ParameterSetName = 'Use')]
        [switch]$List,
        [Parameter(ParameterSetName = 'Use')]
        [Alias('v')]
        [switch]$ShowDestination,
        [Parameter(ParameterSetName = 'Add', Mandatory)]
        [switch]$Add,
        [Parameter(ParameterSetName = 'Remove', Mandatory)]
        [string]$Remove
    )

    if ($Help) {
		Write-Host ""
		Write-Host "Connect to given ssh server" -ForegroundColor Green
        Write-Host @"
Usage: sshto [<Name>] [-List [-v]] [-Help]
       sshto -Add
       sshto -Remove <Alias>

  <Name>     Connect to server (e.g., 'sshto goofy')
  -List      List all servers
  -v         Show SSH destinations as user@host, without ports (requires -List)
  -Add       Prompt for an alias, SSH user, host, and optional port
  -Remove    Delete the named bookmark from the configuration
  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    if ($Add -or $PSBoundParameters.ContainsKey('Remove')) {
        $bookmarkScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'Load-Bookmarks.ps1'
        if ($Add) {
            $aliasName = (Read-Host 'Bookmark alias').Trim()
            $sshUser = (Read-Host 'SSH username').Trim()
            $sshHost = (Read-Host 'SSH hostname or IP address (bracket IPv6 addresses)').Trim()
            $sshPort = (Read-Host 'SSH port (leave blank for the default)').Trim()
            if ($sshUser -notmatch '^(?!-)[^@\s:]+$' -or $sshHost -notmatch '^(?!-)(?:[^@\s:\[\]]+|\[[0-9a-f:.]+\])$') {
                Write-Error 'Enter an SSH username and a hostname or IP address.'
                return
            }
            $destination = "$sshUser@$sshHost"
            if ($sshPort) {
                if ($sshPort -notmatch '^[0-9]{1,5}$' -or [int]$sshPort -lt 1 -or [int]$sshPort -gt 65535) {
                    Write-Error 'The SSH port must be between 1 and 65535.'
                    return
                }
                $destination += ":$([int]$sshPort)"
            }
            & $bookmarkScript -Group SshServerBookmarks -Name $aliasName -Value $destination
        }
        else {
            & $bookmarkScript -Group SshServerBookmarks -Name $Remove -Remove
        }
        return
    }

    if ($ShowDestination -and -not $List) {
        Write-Error '-v requires -List.'
        return
    }

    if ($List) {
        Write-Host "Available SSH servers:" -ForegroundColor Green
        $Global:SshServerBookmarks.psbase.Keys | Sort-Object | ForEach-Object {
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
        Write-Error "Specify a server name (e.g., 'sshto goofy') or use 'sshto -List'."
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
        Write-Error "No SSH server named '$Name'. Run 'sshto -List' for available servers."
		Write-Host ""
    }
}
