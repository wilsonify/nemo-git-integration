param([string]$Directory)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
$folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
$folderBrowser.Description = 'Select Cloned Repository to Remove'
$folderBrowser.SelectedPath = $Directory
if ($folderBrowser.ShowDialog() -ne 'OK') { Show-MessageBox 'Unclone Cancelled' 'No directory selected.'; exit 0 }
$targetDir = $folderBrowser.SelectedPath
if (-not (Test-IsGitRepo $targetDir)) { Show-Error 'Not a Git Repo' 'Selected directory is not a Git repository.'; exit 1 }
if (-not (Show-Confirm 'Confirm Unclone' "This will permanently delete the cloned Git repository:`n$targetDir`n`nAre you sure?")) {
    Show-MessageBox 'Cancelled' 'No changes were made.'; exit 0
}
try {
    Remove-Item -Recurse -Force $targetDir
    Show-MessageBox 'Unclone Success' "Deleted:`n$targetDir"
} catch {
    Show-Error 'Unclone Failed' "Failed to remove:`n$targetDir"
}
