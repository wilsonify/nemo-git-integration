param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$cacheDir = "$env:LOCALAPPDATA\nemo-git-integration\pull_state"
if (-not (Test-Path $cacheDir)) { Show-Error 'State Missing' 'No pull state found to undo.'; exit 1 }
$headFile = "$cacheDir\head_before_pull.txt"
$stashedFile = "$cacheDir\was_stashed.txt"
if (-not (Test-Path $headFile)) { Show-Error 'State Missing' 'Missing saved HEAD commit hash.'; exit 1 }
$originalHead = Get-Content $headFile
$wasStashed = (Get-Content $stashedFile) -eq 'true'
$currentHead = & git -C $Directory rev-parse HEAD
if ($currentHead -eq $originalHead) { Show-MessageBox 'Nothing to Undo' 'Current HEAD matches saved state; no pull to undo.'; exit 0 }
$result = Invoke-Git $Directory @('reset', '--hard', $originalHead)
if ($result.ExitCode -ne 0) { Show-Error 'Reset Failed' "Failed to reset to $originalHead."; exit 1 }
if ($wasStashed) {
    $r = Invoke-Git $Directory @('stash', 'apply')
    if ($r.ExitCode -eq 0) { Show-MessageBox 'Unpull Success' 'Reset to pre-pull state and restored stash.' }
    else { Show-MessageBox 'Unpull Warning' 'Reset succeeded but failed to apply stash.' 'Warning' }
} else {
    Show-MessageBox 'Unpull Success' 'Reset to pre-pull state.'
}
Remove-Item -Recurse -Force $cacheDir -ErrorAction SilentlyContinue
