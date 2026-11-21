# mount specified remote share, using given bookmarks
function mountme {
    [CmdletBinding()]
    param(
        [string]$Name,
        [switch]$Help,
		[switch]$List,
		[switch]$Umount
    )

    if ($Help) {
		Write-Host ""
		Write-Host "Mount specified networks share" -ForegroundColor Green
        Write-Host @"
Usage: mountme [<Name>] [-List] [-Umount] [-Help]

  <Name>     Mount network share (e.g., 'mountme nas')
  -List      List all bookmarks
  -Umount    Remove specified network share mount point
  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    if ($List) {
        Write-Host "Available network share bookmarks:" -ForegroundColor Green
        $NetworkShareBookmarks.Keys | Sort-Object | ForEach-Object { Write-Host "  $_" -ForegroundColor Cyan }
		Write-Host ""
        return
    }

    if (-not $Name) {
        Write-Error "Specify a bookmark name (e.g., 'mountme nas') or use 'mountme --list'."
		Write-Host ""
        return
    }

    if ($NetworkShareBookmarks.ContainsKey($Name)) {
		$target = $Global:NetworkShareBookmarks[$Name]

		if ($target -match '^([^|]+)\|([^|]+)\|([^|]+)\|(.+)$') {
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
        Write-Error "No network share bookmark named '$Name'. Run 'mountme --list' for available bookmarks."
		Write-Host ""
    }
}
