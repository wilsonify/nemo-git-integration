param([string]$Directory, [string[]]$Files)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
if ($Files.Count -eq 0) { Show-Error 'No Files Selected' 'Please select one or more files to uncommit.'; exit 1 }
$lastHash = & git -C $Directory log -1 --pretty=format:%H
$lastMsg = & git -C $Directory log -1 --pretty=format:%s
$filesInCommit = & git -C $Directory diff-tree --no-commit-id --name-only -r $lastHash
$match = $false
foreach ($file in $Files) {
    $fileName = Split-Path $file -Leaf
    if ($filesInCommit -contains $fileName -or $filesInCommit -contains (Resolve-Path $file -Relative -RelativeBasePath $Directory 2>$null)) {
        $match = $true; break
    }
    if ($filesInCommit -contains $file.Replace("$Directory\", '')) { $match = $true; break }
}
if (-not $match) { Show-Error 'No Matching Commit' 'The last commit does not include the selected files. Cannot uncommit safely.'; exit 1 }
if (-not (Show-Confirm 'Confirm Undo Commit' "Undo the last commit?`n`nCommit message:`n$lastMsg")) { exit 0 }
$result = Invoke-Git $Directory @('reset', '--soft', 'HEAD~1')
if ($result.ExitCode -eq 0) { Show-MessageBox 'Uncommit Successful' 'Last commit has been undone.`nYour changes are now staged.' }
else { Show-Error 'Uncommit Failed' 'Failed to undo the last commit.' }
