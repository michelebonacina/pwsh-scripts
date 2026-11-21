# goto specified path, using path bookmarks
function goto {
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
		Write-Host "Go to given path directory" -ForegroundColor Green
        Write-Host @"
Usage: goto [<Name>] [-List [-v]] [-Help]

  <Name>     Jump to bookmark (e.g., 'goto proj')
  -List      List all bookmarks
  -v         Show folder paths (requires -List)
  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    if ($ShowDestination -and -not $List) {
        Write-Error '-v requires -List.'
        return
    }

    if ($List) {
        Write-Host "Available path bookmarks:" -ForegroundColor Green
        $PathBookmarks.Keys | Sort-Object | ForEach-Object {
            $line = "  $_"
            if ($ShowDestination) {
                $line += " -> $($PathBookmarks[$_])"
            }
            Write-Host $line -ForegroundColor Cyan
        }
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
