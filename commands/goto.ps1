# goto specified path, using path bookmarks
function goto {
    [CmdletBinding()]
    param(
        [string]$Name,
        [switch]$Help,
		[switch]$List
    )

    if ($Help) {
		Write-Host ""
		Write-Host "Go to given path directory" -ForegroundColor Green
        Write-Host @"
Usage: goto [<Name>] [-List] [-Help]

  <Name>     Jump to bookmark (e.g., 'goto proj')
  -List      List all bookmarks
  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    if ($List) {
        Write-Host "Available path bookmarks:" -ForegroundColor Green
        $PathBookmarks.Keys | Sort-Object | ForEach-Object { Write-Host "  $_" -ForegroundColor Cyan }
		Write-Host ""
        return
    }

    if (-not $Name) {
        Write-Error "Specify a bookmark name (e.g., 'goto proj') or use 'goto --list'."
		Write-Host ""
        return
    }

    if ($PathBookmarks.ContainsKey($Name)) {
        Set-Location $PathBookmarks[$Name]
    }
    else {
        Write-Error "No path bookmark named '$Name'. Run 'goto --list' for available bookmarks."
		Write-Host ""
    }
}
