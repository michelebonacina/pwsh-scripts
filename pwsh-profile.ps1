# Load bookmarks in a separate scope so temporary variables stay private.
& (Join-Path $PSScriptRoot 'Load-Bookmarks.ps1')

# Dot-source commands to make their functions available in the current session.
. (Join-Path $PSScriptRoot 'commands/goto.ps1')
. (Join-Path $PSScriptRoot 'commands/sshto.ps1')
. (Join-Path $PSScriptRoot 'commands/nvmuse.ps1')
. (Join-Path $PSScriptRoot 'commands/mountme.ps1')

# help with list all extra commands
function helpme {
	Write-Host "Available commands:" -ForegroundColor Green
	Write-Host "  goto    - go to given path" -ForegroundColor Cyan
	Write-Host "  sshto   - connect to an SSH server or open a local tunnel" -ForegroundColor Cyan
	Write-Host "  nvmuse  - switch to configured node version" -ForegroundColor Cyan
	Write-Host "  mountme - mount a given remote share" -ForegroundColor Cyan
	Write-Host "Use -Add or -Remove <Alias> to edit bookmarks. Use -Help for command options."
	Write-Host "Use -List -v for bookmark details; mountme -List -v shows saved passwords."
	Write-Host ""
}

# starts Oh My PoSH
oh-my-posh init pwsh --config C:\Users\miche\.cinnatheme.omp.json | Invoke-Expression
