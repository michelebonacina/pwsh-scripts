# connect to specified ssh server, using specified alias
# Bookmark format: [jump1|jump2|...|]target, where each hop is user@host[:port].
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
  -Add       Prompt for an alias, SSH user, host, and optional port, then
             for optional ProxyJump servers (in connection order)
  -Remove    Delete the named bookmark from the configuration
  -Help      Show this help

Bookmarks with jump servers run 'ssh -J U1@S1[:port],... U2@S2'.

"@ -ForegroundColor Yellow
        return
    }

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
                $hops = @($Global:SshServerBookmarks[$_] -split '\|' | ForEach-Object { $_.Trim() -replace ':\d+$', '' })
                $line += " -> $($hops[-1])"
                if ($hops.Count -gt 1) {
                    $line += " via $($hops[0..($hops.Count - 2)] -join ', ')"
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
        $hops = @($Global:SshServerBookmarks[$Name] -split '\|' | ForEach-Object { $_.Trim() })
        if ($hops -contains '') {
            Write-Error "SSH bookmark '$Name' has an empty hop. Expected 'user@host[:port]' entries separated by '|'."
            Write-Host ""
            return
        }

        $sshArgs = @()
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

        ssh @sshArgs
    }
    else {
        Write-Error "No SSH server named '$Name'. Run 'sshto -List' for available servers."
        Write-Host ""
    }
}
