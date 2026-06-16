param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
if (-not $Directory -or -not (Test-Path $Directory)) { Show-Error 'Invalid Destination' "Destination folder is not valid: $Directory"; exit 1 }
$repoUrl = Show-InputBox 'Git Clone' 'Enter the Git repository URL:'
if (-not $repoUrl) { Show-Error 'No URL Entered' 'You must enter a repository URL.'; exit 1 }
$repoName = [System.IO.Path]::GetFileNameWithoutExtension($repoUrl) -replace '[^a-zA-Z0-9._-]', ''
if (-not $repoName) { $repoName = 'repository' }
$clonePath = Join-Path $Directory $repoName
if (Test-Path $clonePath) { Show-Error 'Clone Target Exists' "The folder already exists:`n$clonePath"; exit 1 }
$result = Invoke-Git $Directory @('clone', $repoUrl, $clonePath)
if ($result.ExitCode -eq 0) {
    Show-MessageBox 'Clone Success' "Repository cloned successfully to:`n$clonePath"
} else {
    Show-Error 'Clone Failed' "Git reported an error:`n$($result.Output)"
}
