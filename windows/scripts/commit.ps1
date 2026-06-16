param([string]$Directory, [string[]]$Files)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
if ($Files.Count -eq 0) { Show-Error 'No Files Selected' 'Please select one or more files to commit.'; exit 1 }
foreach ($file in $Files) {
    if ($file -match '[\$`|;&]') { Show-Error 'Invalid File Path' "Invalid file path detected:`n$file"; exit 1 }
    & git -C $Directory add $file 2>$null
}
$msg = Show-InputBox 'Git Commit' 'Enter a commit message:'
if (-not $msg) { Show-MessageBox 'Empty Commit Message' 'No commit message entered. Commit aborted.' 'Warning'; exit 1 }
$result = Invoke-Git $Directory @('commit', '-m', $msg)
if ($result.ExitCode -eq 0) {
    Show-MessageBox 'Commit Successful' "Your changes have been committed:`n`n$msg"
} else {
    Show-Error 'Commit Failed' "There was an error committing your changes.`n$($result.Output)"
}
