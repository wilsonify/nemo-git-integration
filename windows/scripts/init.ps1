param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
if (-not $Directory -or -not (Test-Path $Directory)) { Show-Error 'Invalid Directory' "Directory not found: $Directory"; exit 1 }
$result = Invoke-Git $Directory @('init')
if ($result.ExitCode -eq 0) {
    Show-MessageBox 'Git Init Success' "Initialized empty Git repository in:`n$(Join-Path $Directory '.git')"
} else {
    Show-Error 'Git Init Failed' "Could not initialize Git repository.`n$($result.Output)"
}
