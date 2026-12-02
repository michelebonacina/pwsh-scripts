# mount specified remote share, using given bookmarks
function mountme {
    [CmdletBinding(DefaultParameterSetName = 'Use')]
    param(
        [Parameter(ParameterSetName = 'Use', Position = 0)]
        [string]$Name,
        [switch]$Help,
        [Parameter(ParameterSetName = 'Use')]
        [switch]$List,
        [Parameter(ParameterSetName = 'Use')]
        [switch]$Umount,
        [Parameter(ParameterSetName = 'Use')]
        [Alias('v')]
        [switch]$ShowDestination,
        [Parameter(ParameterSetName = 'Add', Mandatory)]
        [switch]$Add,
        [Parameter(ParameterSetName = 'Remove', Mandatory)]
        [string]$Remove,
        [Parameter(ParameterSetName = 'Active', Mandatory)]
        [switch]$Active
    )

    if ($Help) {
		Write-Host ""
		Write-Host "Mount specified network share" -ForegroundColor Green
        Write-Host @"
Usage: mountme [<Name>] [-List [-v]] [-Umount] [-Help]
       mountme -Add
       mountme -Remove <Alias>
       mountme -Active

  <Name>     Mount network share (e.g., 'mountme nas')
  -List      List all bookmarks
  -v         Show drive letters, remote paths, usernames, and unmasked passwords (requires -List)
  -Add       Prompt for an alias, drive letter, remote path, username, and password
  -Remove    Delete the named bookmark without unmounting the drive
  -Active    List current active mount points
  -Umount    Remove specified network share mount point
  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    if ($Active) {
        Write-Host "Active network share mount points:" -ForegroundColor Green
        net use | ForEach-Object {
            Write-Host $_
        }
        return
    }

    if ($Add -or $PSBoundParameters.ContainsKey('Remove')) {
        $bookmarkScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'Load-Bookmarks.ps1'
        if ($Add) {
            $aliasName = (Read-Host 'Bookmark alias').Trim()
            $drive = (Read-Host 'Drive letter (e.g., Y:)').Trim()
            $remotePath = (Read-Host 'Remote UNC path (e.g., \\server\share)').Trim()
            $shareUser = (Read-Host 'Username (e.g., DOMAIN\user)').Trim()
            if ($drive -notmatch '^[a-z]:?$' -or $remotePath -notmatch '^\\\\[^\\|]+\\[^\\|]+' -or
                $remotePath.Contains('|') -or -not $shareUser -or $shareUser.Contains('|')) {
                Write-Error 'Enter a valid drive letter, UNC path, and username. The path and username cannot contain |.'
                return
            }
            $drive = $drive.TrimEnd(':').ToUpperInvariant() + ':'
            $securePassword = Read-Host 'Password (leave blank to prompt when mounting)' -AsSecureString
            $sharePassword = '*'
            if ($null -ne $securePassword -and $securePassword.Length -gt 0) {
                try {
                    $sharePassword = [System.Net.NetworkCredential]::new('', $securePassword).Password
                }
                finally {
                    $securePassword.Dispose()
                }
            }
            & $bookmarkScript -Group NetworkShareBookmarks -Name $aliasName -Value "$drive|$remotePath|$shareUser|$sharePassword"
        }
        else {
            & $bookmarkScript -Group NetworkShareBookmarks -Name $Remove -Remove
        }
        return
    }

    if ($ShowDestination -and -not $List) {
        Write-Error '-v requires -List.'
        return
    }

    $sharePattern = '^([^|]+)\|([^|]+)\|([^|]+)\|(.+)$'
    if ($List) {
        if ($ShowDestination) {
            Write-Warning 'Saved passwords are displayed in plain text. Avoid using -List -v in a shared or recorded session.'
        }
        Write-Host "Available network share bookmarks:" -ForegroundColor Green
        $NetworkShareBookmarks.psbase.Keys | Sort-Object | ForEach-Object {
            $line = "  $_"
            if ($ShowDestination) {
                if ($NetworkShareBookmarks[$_] -match $sharePattern) {
                    $line += " -> $($Matches[1]) $($Matches[2]) (username: $($Matches[3]), password: $($Matches[4]))"
                }
                else {
                    $line += ' -> (invalid share bookmark)'
                }
            }
            Write-Host $line -ForegroundColor Cyan
        }
		Write-Host ""
        return
    }

    if (-not $Name) {
        Write-Error "Specify a bookmark name (e.g., 'mountme nas') or use 'mountme -List'."
		Write-Host ""
        return
    }

    if ($NetworkShareBookmarks.ContainsKey($Name)) {
		$target = $Global:NetworkShareBookmarks[$Name]

		if ($target -match $sharePattern) {
			# Matches drive:|network_path → split drive from network path
			$localDrive = $matches[1]
			$networkPath = $matches[2]
			$username = $matches[3]
			$password = $matches[4]

			if ($Umount) {
				net use $localDrive	 /delete
			}
			else {
				net use $localDrive $networkPath /user:$username $password
			}
			net use
		}
		else {
			# Bookmark configuration error
			Write-Error "Wrong mountme bookmark configuration."
			Write-Host ""
			return
		}
    }
    else {
        Write-Error "No network share bookmark named '$Name'. Run 'mountme -List' for available bookmarks."
		Write-Host ""
    }
}
