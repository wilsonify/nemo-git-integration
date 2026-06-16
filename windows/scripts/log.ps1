param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$result = Invoke-Git $Directory @('log', '--graph', '--decorate', '--oneline', '--simplify-by-decoration')
if ($result.ExitCode -eq 0) {
    Show-TextBox "Git Log: $(Split-Path $Directory -Leaf)" $result.Output
} else {
    Show-Error 'Git Error' "git log failed:`n$($result.Output)"
}
