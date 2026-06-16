param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
if (-not (Test-IsGitRepo $Directory)) { Show-Error 'No Git Repo' 'This directory is not a Git repository.'; exit 1 }
if (-not (Show-Confirm 'Confirm Uninit' "This will permanently delete the .git directory in:`n$Directory`n`nAll Git history will be lost.`nDo you want to continue?")) {
    Show-MessageBox 'Uninit Cancelled' 'No changes were made.'; exit 0
}
try {
    Remove-Item -Recurse -Force (Join-Path $Directory '.git')
    Show-MessageBox 'Git Uninit Success' 'Removed .git directory.`nThis directory is no longer a Git repository.'
} catch {
    Show-Error 'Git Uninit Failed' 'Could not remove the .git directory.'
}
