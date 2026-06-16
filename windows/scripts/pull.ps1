param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$stashBefore = $false
if (& git -C $Directory status --porcelain) {
    $stashBefore = Show-Confirm 'Uncommitted Changes' 'You have local changes. Stash before pulling?'
    if (-not $?) { exit 0 }
}
$fetchResult = Invoke-Git $Directory @('fetch')
if ($fetchResult.ExitCode -ne 0) { Show-Error 'Git Fetch Failed' $fetchResult.Output; exit 1 }
if ($stashBefore) {
    $stashResult = Invoke-Git $Directory @('stash', 'push', '-u')
    if ($stashResult.ExitCode -ne 0) { Show-Error 'Stash Failed' $stashResult.Output; exit 1 }
}
$cacheDir = "$env:LOCALAPPDATA\nemo-git-integration\pull_state"
New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null
$headBefore = & git -C $Directory rev-parse HEAD
Set-Content -Path "$cacheDir\head_before_pull.txt" -Value $headBefore
Set-Content -Path "$cacheDir\was_stashed.txt" -Value $stashBefore.ToString().ToLower()
$pullResult = Invoke-Git $Directory @('pull', '--rebase')
if ($stashBefore) { & git -C $Directory stash pop 2>$null | Out-Null }
if ($pullResult.ExitCode -eq 0) {
    Show-MessageBox 'Git Pull Successful' $pullResult.Output
} else {
    Show-Error 'Git Pull Error' $pullResult.Output
}
