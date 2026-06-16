param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
$remotes = & git -C $Directory remote
if (-not $remotes) { Show-Error 'No Remotes' 'No Git remotes found in this repository.'; exit 1 }
$remote = Show-ListBox 'Select Remote' 'Choose the remote to fetch from:' @($remotes)
if (-not $remote) { Show-MessageBox 'Cancelled' 'No remote selected. Fetch aborted.'; exit 0 }
$result = Invoke-Git $Directory @('fetch', $remote)
if ($result.ExitCode -eq 0) {
    Show-MessageBox 'Fetch Complete' "Fetched from '$remote' successfully."
} else {
    Show-Error 'Git Fetch Error' "Failed to fetch from '$remote':`n$($result.Output)"
}
