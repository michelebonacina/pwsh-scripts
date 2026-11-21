# switch Node version based on .nvmrc
function nvmuse {
    [CmdletBinding()]
    param(
		[switch]$Help
    )

    if ($Help) {
		Write-Host ""
		Write-Host "Switch Node version based on .nvmrc" -ForegroundColor Green
        Write-Host @"
Usage: nvmuse [-Help]

  -Help      Show this help

"@ -ForegroundColor Yellow
        return
    }

    # get current node version
    $currentVersion = node --version
    if ($LASTEXITCODE -ne 0 -or -not $currentVersion) {
        Write-Error "Failed to get current Node version. Is Node installed?"
        Write-Host ""
        return
    }

    # read expected version from .nvmrc
    if (Test-Path .nvmrc) {
        $nvmrcVersion = Get-Content .nvmrc | ForEach-Object { $_.Trim() } | Select-Object -First 1
        if ($nvmrcVersion) {
            # normalize versions for comparison (remove 'v' prefix if present)
            $currentNormalized = $currentVersion -replace '^v', ''
            $nvmrcNormalized = $nvmrcVersion -replace '^v', ''

            # compare versions
            if ($currentNormalized -eq $nvmrcNormalized) {
                Write-Host "Already using Node version $currentVersion (matches .nvmrc)" -ForegroundColor Green
                Write-Host ""
                return
            }

            # versions differ, switch to the version from .nvmrc
            nvm use $nvmrcVersion
        } else {
            Write-Warning "No valid version found in .nvmrc"
            Write-Host ""
        }
    } else {
        Write-Warning ".nvmrc file not found"
        Write-Host ""
    }
}
