param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$branch = & git -C $Directory rev-parse --abbrev-ref HEAD
$upstream = & git -C $Directory rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null
if (-not $upstream) { Show-Error 'No Upstream' "Branch '$branch' has no upstream to unpush from."; exit 1 }
$num = Show-InputBox 'Undo Git Push' 'How many commits do you want to unpush from the remote?'
if (-not $num -or $num -notmatch '^\d+$') { Show-Error 'Invalid Input' 'Please enter a valid number of commits.'; exit 1 }
if (-not (Show-Confirm 'Confirm Unpush' "This will remove the last $num commit(s) from remote '$upstream' using --force-with-lease.`nProceed?")) { exit 0 }
$result = Invoke-Git $Directory @('push', '--force-with-lease', 'origin', "HEAD~$num`:refs/heads/$branch")
if ($result.ExitCode -eq 0) { Show-MessageBox 'Unpush Successful' "Last $num commit(s) removed from remote '$upstream'." }
else { Show-Error 'Unpush Failed' 'Unpush failed. The remote may have moved. Try again after fetching.' }
