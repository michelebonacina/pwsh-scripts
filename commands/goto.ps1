# goto specified path, using path bookmarks
function goto {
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
		Write-Host "Go to given path directory" -ForegroundColor Green
        Write-Host @"
Usage: goto [<Name>] [-List [-v]] [-Help]
       goto -Add
       goto -Remove <Alias>

  <Name>     Jump to bookmark (e.g., 'goto proj')
  -List      List all bookmarks
  -v         Show folder paths (requires -List)
  -Add       Prompt for an alias and folder path, then save the bookmark
  -Remove    Delete the named bookmark from the configuration
  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    if ($Add -or $PSBoundParameters.ContainsKey('Remove')) {
        $bookmarkScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'Load-Bookmarks.ps1'
        if ($Add) {
            $aliasName = (Read-Host 'Bookmark alias').Trim()
            $path = (Read-Host 'Folder path').Trim()
            & $bookmarkScript -Group PathBookmarks -Name $aliasName -Value $path
        }
        else {
            & $bookmarkScript -Group PathBookmarks -Name $Remove -Remove
        }
        return
    }

    if ($ShowDestination -and -not $List) {
        Write-Error '-v requires -List.'
        return
    }

    if ($List) {
        Write-Host "Available path bookmarks:" -ForegroundColor Green
        $PathBookmarks.psbase.Keys | Sort-Object | ForEach-Object {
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
