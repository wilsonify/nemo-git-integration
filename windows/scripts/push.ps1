param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$branch = & git -C $Directory rev-parse --abbrev-ref HEAD
$upstream = & git -C $Directory rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null
if (-not $upstream) {
    $remote = & git -C $Directory remote
    if (-not $remote) { Show-Error 'No Remote' 'No remote configured.'; exit 1 }
    if (-not (Show-Confirm 'Set Upstream?' "Upstream is not set for branch '$branch'.`nDo you want to set it and push?")) {
        Show-MessageBox 'Push Cancelled' 'Push was cancelled.'; exit 0
    }
    $result = Invoke-Git $Directory @('push', '--set-upstream', $remote, $branch)
    if ($result.ExitCode -eq 0) { Show-MessageBox 'Push Successful' "Branch '$branch' pushed and upstream set." }
    else { Show-Error 'Push Failed' "Failed to push and set upstream.`n$($result.Output)" }
} else {
    $result = Invoke-Git $Directory @('push')
    if ($result.ExitCode -eq 0) { Show-MessageBox 'Push Successful' "Changes pushed to '$upstream'." }
    else { Show-Error 'Push Failed' "Failed to push to '$upstream'.`n$($result.Output)" }
}
