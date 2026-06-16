param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$prevBranch = & git -C $Directory rev-parse --abbrev-ref HEAD
$branches = & git -C $Directory branch -a | ForEach-Object { $_ -replace '^\*?\s*', '' -replace '^remotes/origin/', '' } | Sort-Object -Unique
$branches = $branches | Where-Object { $_ -notmatch 'HEAD detached' }
$branchName = Show-ListBox 'Git Branch' 'Select an existing branch:' @($branches + '[New Branch]')
if (-not $branchName) { exit 0 }
if ($branchName -eq '[New Branch]') {
    $branchName = Show-InputBox 'Git Create Branch' 'Enter the new branch name:'
    if (-not $branchName) { exit 0 }
    & git -C $Directory checkout -b $branchName
} else {
    & git -C $Directory checkout $branchName
}
$cacheDir = "$env:LOCALAPPDATA\nemo-git-integration"
New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null
Set-Content -Path "$cacheDir\prev_branch.txt" -Value $prevBranch
Set-Content -Path "$cacheDir\current_branch.txt" -Value $branchName
