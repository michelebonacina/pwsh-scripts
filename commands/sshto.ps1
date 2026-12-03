# Connect to a bookmarked SSH server or open a local tunnel.
# Bookmark format: [jump1|jump2|...|]target[ => local_port:remote_host:remote_port].
# Each SSH hop is user@host[:port].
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
        Write-Host "Connect to a bookmarked SSH server or open a local tunnel" -ForegroundColor Green
        Write-Host @"
Usage: sshto [<Name>] [-List [-v]] [-Help]
       sshto -Add
       sshto -Remove <Alias>

  <Name>     Open the named SSH session or tunnel (e.g., 'sshto service')
  -List      List SSH and tunnel bookmarks
  -v         Show SSH destinations without their SSH ports, plus tunnel endpoints
  -Add       Prompt for an alias, SSH target, optional jump servers, and an
             optional local tunnel in local_port:remote_host:remote_port format
  -Remove    Delete the named bookmark (does not stop a running tunnel)
  -Help      Show this help

A tunnel forwards 127.0.0.1:local_port to remote_host:remote_port as seen
from the final SSH server. Use brackets for a remote IPv6 address. It runs
in the foreground without a remote shell; press Ctrl+C to stop it.

"@ -ForegroundColor Yellow
        return
    }

    # Use the same forwarding validation for interactive input and saved bookmarks.
    $parseForward = {
        param([string]$Forward)
        if ($Forward -notmatch '\A([0-9]{1,5}):([a-z0-9_][a-z0-9_.-]*|\[[0-9a-f:.]+\]):([0-9]{1,5})\z') {
            return
        }
        $localPort = [int]$Matches[1]
        $remoteHost = $Matches[2]
        $remotePort = [int]$Matches[3]
        if ($localPort -lt 1 -or $localPort -gt 65535 -or $remotePort -lt 1 -or $remotePort -gt 65535) {
            return
        }
        if ($remoteHost.StartsWith('[')) {
            $address = $null
            if (-not [ipaddress]::TryParse($remoteHost.Trim('[', ']'), [ref]$address) -or
                $address.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetworkV6) {
                return
            }
        }
        "${localPort}:${remoteHost}:${remotePort}"
    }
    $forwardError = 'Expected local_port:remote_host:remote_port, with ports from 1 to 65535 and IPv6 addresses in brackets.'

    if ($Add -or $PSBoundParameters.ContainsKey('Remove')) {
        $bookmarkScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'Load-Bookmarks.ps1'
        if ($Add) {
            # Prompt for one hop; returns user@host[:port], '' when skipped, or $null when invalid.
            $readHop = {
                param([string]$Label, [bool]$Optional)
                $suffix = if ($Optional) { ' (leave blank to finish)' } else { '' }
                $sshUser = (Read-Host "$Label username$suffix").Trim()
                if ($Optional -and -not $sshUser) {
                    return ''
                }
                $sshHost = (Read-Host "$Label hostname or IP address (bracket IPv6 addresses)").Trim()
                $sshPort = (Read-Host "$Label port (leave blank for the default)").Trim()
                if ($sshUser -notmatch '^(?!-)[^@\s:|,]+$' -or $sshHost -notmatch '^(?!-)(?:[^@\s:|,\[\]]+|\[[0-9a-f:.]+\])$') {
                    Write-Error "Enter a $Label username and a hostname or IP address."
                    return $null
                }
                $hop = "$sshUser@$sshHost"
                if ($sshPort) {
                    if ($sshPort -notmatch '^[0-9]{1,5}$' -or [int]$sshPort -lt 1 -or [int]$sshPort -gt 65535) {
                        Write-Error "The $Label port must be between 1 and 65535."
                        return $null
                    }
                    $hop += ":$([int]$sshPort)"
                }
                return $hop
            }

            $aliasName = (Read-Host 'Bookmark alias').Trim()
            $target = & $readHop 'SSH' $false
            if (-not $target) {
                return
            }

            $jumps = @()
            while ($true) {
                $jump = & $readHop "Jump server $($jumps.Count + 1)" $true
                if ($null -eq $jump) {
                    return
                }
                if ($jump -eq '') {
                    break
                }
                $jumps += $jump
            }

            $destination = (@($jumps) + $target) -join '|'
            $forward = (Read-Host 'Local tunnel (local_port:remote_host:remote_port; leave blank for a shell)').Trim()
            if ($forward) {
                $forward = & $parseForward $forward
                if (-not $forward) {
                    Write-Error $forwardError
                    return
                }
                $destination += " => $forward"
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
        Write-Host "Available SSH and tunnel bookmarks:" -ForegroundColor Green
        $Global:SshServerBookmarks.psbase.Keys | Sort-Object | ForEach-Object {
            $line = "  $_"
            $bookmark = $Global:SshServerBookmarks[$_] -split ' => ', 2
            if ($ShowDestination) {
                $hops = @($bookmark[0] -split '\|' | ForEach-Object { $_.Trim() -replace ':\d+$', '' })
                $line += " -> $($hops[-1])"
                if ($hops.Count -gt 1) {
                    $line += " via $($hops[0..($hops.Count - 2)] -join ', ')"
                }
                if ($bookmark.Count -eq 2) {
                    $line += " (tunnel: 127.0.0.1:$($bookmark[1].Trim()))"
                }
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
        $bookmark = $Global:SshServerBookmarks[$Name] -split ' => ', 2
        $hops = @($bookmark[0] -split '\|' | ForEach-Object { $_.Trim() })
        if ($hops -contains '') {
            Write-Error "SSH bookmark '$Name' has an empty hop. Expected 'user@host[:port]' entries separated by '|'."
            Write-Host ""
            return
        }

        $sshArgs = @()
        if ($bookmark.Count -eq 2) {
            $forward = & $parseForward $bookmark[1].Trim()
            if (-not $forward) {
                Write-Error "Invalid tunnel in SSH bookmark '$Name'. $forwardError"
                return
            }
            # Bind only to loopback and fail if SSH cannot establish the listener.
            $sshArgs += @('-N', '-o', 'ExitOnForwardFailure=yes', '-L', "127.0.0.1:$forward")
        }
        if ($hops.Count -gt 1) {
            # ssh -J accepts user@host[:port] hops separated by commas.
            $sshArgs += @('-J', ($hops[0..($hops.Count - 2)] -join ','))
        }

        $target = $hops[-1]
        if ($target -match '^(.+):(\d+)$') {
            # Matches user@host:port → split and add -p
            $sshArgs += @('-p', $matches[2])
            $target = $matches[1]
        }
        $sshArgs += $target

        if ($bookmark.Count -eq 2) {
            $endpoints = $forward -split ':', 2
            Write-Host "Starting tunnel '$Name': 127.0.0.1:$($endpoints[0]) -> $($endpoints[1]) via $($hops[-1]). Press Ctrl+C to stop."
        }
        ssh @sshArgs
    }
    else {
        Write-Error "No SSH server named '$Name'. Run 'sshto -List' for available servers."
        Write-Host ""
    }
}
