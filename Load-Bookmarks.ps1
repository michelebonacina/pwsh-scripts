# Load bookmarks from bookmarks.json beside this script.
$bookmarkGroups = @{
    PathBookmarks = @{}
    SshServerBookmarks = @{}
    NetworkShareBookmarks = @{}
}
foreach ($name in $bookmarkGroups.Keys) {
    Set-Variable -Name $name -Scope Global -Value $bookmarkGroups[$name]
}

$bookmarksPath = Join-Path $PSScriptRoot 'bookmarks.json'
try {
    if (-not (Test-Path -LiteralPath $bookmarksPath -ErrorAction Stop)) {
        return
    }

    $json = Get-Content -LiteralPath $bookmarksPath -Raw -Encoding UTF8 -ErrorAction Stop
    if ($json -notmatch '^\s*\{') {
        throw 'Expected a JSON object.'
    }

    $jsonOptions = @{ ErrorAction = 'Stop' }
    if ($PSVersionTable.PSVersion -ge '7.5') {
        # Keep JSON strings as strings, even if they look like dates.
        $jsonOptions.DateKind = 'String'
    }
    $config = ConvertFrom-Json -InputObject $json @jsonOptions
}
catch {
    Write-Warning "Could not load '$bookmarksPath'. Check that it is readable and contains a valid JSON object."
    return
}

foreach ($name in $bookmarkGroups.Keys) {
    $section = $config.PSObject.Properties[$name]
    if ($null -eq $section) {
        continue
    }
    if ($section.Value -isnot [System.Management.Automation.PSCustomObject]) {
        Write-Warning "Ignoring '$name' in '$bookmarksPath': expected a JSON object."
        continue
    }

    foreach ($entry in $section.Value.PSObject.Properties) {
        if ($entry.Value -isnot [string] -or [string]::IsNullOrWhiteSpace($entry.Value)) {
            Write-Warning "Ignoring bookmark '$($entry.Name)' in '$name': expected a non-empty string."
            continue
        }
        $bookmarkGroups[$name][$entry.Name] = $entry.Value
    }
}
