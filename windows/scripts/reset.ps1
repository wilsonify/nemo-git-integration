param([string]$Directory, [string[]]$Files)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
if (-not (Show-Confirm 'Confirm Reset' 'This will discard local changes to the selected files.`n`nDo you want to continue?')) {
    Show-MessageBox 'Reset Cancelled' 'No changes were made.'; exit 0
}
$errors = @()
foreach ($file in $Files) {
    $r = Invoke-Git $Directory @('restore', $file)
    if ($r.ExitCode -ne 0) { $errors += $file }
}
if ($errors.Count -eq 0) { Show-MessageBox 'Restore Complete' 'All selected files were restored.' }
else { Show-Error 'Restore Incomplete' "Some files could not be restored:`n`n$($errors -join "`n")" }
