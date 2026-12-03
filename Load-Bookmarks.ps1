# Load bookmarks, or update a single entry before reloading the session tables.
# SSH tunnel bookmarks remain strings; sshto interprets the optional ' => ' suffix.
[CmdletBinding()]
param(
    [ValidateSet('PathBookmarks', 'SshServerBookmarks', 'NetworkShareBookmarks')]
    [string]$Group,
    [string]$Name,
    [string]$Value,
    [switch]$Remove
)

$bookmarkGroups = @{
    PathBookmarks = @{}
    SshServerBookmarks = @{}
    NetworkShareBookmarks = @{}
}
$bookmarksPath = Join-Path $PSScriptRoot 'bookmarks.json'
try {
    $exists = Test-Path -LiteralPath $bookmarksPath -ErrorAction Stop
    $config = [pscustomobject]@{}
    if ($exists) {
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
}
catch {
    $message = "Could not load '$bookmarksPath'. Check that it is readable and contains a valid JSON object."
    if ($Group) {
        Write-Error "$message No bookmark changes were saved."
        return
    }
    Write-Warning $message
    $config = [pscustomobject]@{}
}

if ($Group) {
    if ([string]::IsNullOrWhiteSpace($Name) -or (-not $Remove -and [string]::IsNullOrWhiteSpace($Value))) {
        Write-Error 'A bookmark needs a non-empty name and, when adding, a non-empty value.'
        return
    }

    $section = $config.PSObject.Properties[$Group]
    if ($null -ne $section -and $section.Value -isnot [System.Management.Automation.PSCustomObject]) {
        Write-Error "Cannot update '$Group': expected a JSON object. No bookmark changes were saved."
        return
    }

    $entries = if ($null -eq $section) { [pscustomobject]@{} } else { $section.Value }
    $existing = $entries.PSObject.Properties[$Name]
    if ($Remove) {
        if ($null -eq $existing) {
            Write-Warning "No bookmark named '$Name'. Use -List to see available aliases."
            return
        }
        $entries.PSObject.Properties.Remove($existing.Name)
    }
    else {
        if ($null -ne $existing) {
            Write-Error "A bookmark named '$Name' already exists in '$Group'."
            return
        }
        $entries.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new($Name, $Value))
        if ($null -eq $section) {
            $config.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new($Group, $entries))
        }
    }

    # Write beside the destination so a failed write does not truncate the config.
    $tempPath = "$bookmarksPath.$([guid]::NewGuid()).tmp"
    try {
        $updatedJson = ConvertTo-Json -InputObject $config -Depth 100 -ErrorAction Stop -WarningAction Stop
        [IO.File]::WriteAllText($tempPath, $updatedJson + [Environment]::NewLine)
        if ($exists) {
            [IO.File]::Replace($tempPath, $bookmarksPath, [NullString]::Value)
        }
        else {
            [IO.File]::Move($tempPath, $bookmarksPath)
        }
    }
    catch {
        Write-Error "Could not save '$bookmarksPath'. No bookmark changes were saved."
        return
    }
    finally {
        if ([IO.File]::Exists($tempPath)) {
            Remove-Item -LiteralPath $tempPath -ErrorAction SilentlyContinue
        }
    }
}

foreach ($groupName in $bookmarkGroups.Keys) {
    $section = $config.PSObject.Properties[$groupName]
    if ($null -eq $section) {
        continue
    }
    if ($section.Value -isnot [System.Management.Automation.PSCustomObject]) {
        Write-Warning "Ignoring '$groupName' in '$bookmarksPath': expected a JSON object."
        continue
    }

    foreach ($entry in $section.Value.PSObject.Properties) {
        if ($entry.Value -isnot [string] -or [string]::IsNullOrWhiteSpace($entry.Value)) {
            Write-Warning "Ignoring bookmark '$($entry.Name)' in '$groupName': expected a non-empty string."
            continue
        }
        $bookmarkGroups[$groupName][$entry.Name] = $entry.Value
    }
}

foreach ($groupName in $bookmarkGroups.Keys) {
    Set-Variable -Name $groupName -Scope Global -Value $bookmarkGroups[$groupName]
}

if ($Group) {
    $action = if ($Remove) { 'Removed' } else { 'Added' }
    Write-Host "$action bookmark '$Name'." -ForegroundColor Green
}
