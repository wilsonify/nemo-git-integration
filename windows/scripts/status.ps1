param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$result = Invoke-Git $Directory @('status')
if ($result.ExitCode -eq 0) {
    Show-TextBox "Git Status: $(Split-Path $Directory -Leaf)" $result.Output
} else {
    Show-Error 'Git Error' "git status failed:`n$($result.Output)"
}
