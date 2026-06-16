param([string]$Directory, [string[]]$Files)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
if ($Files.Count -eq 0) { Show-Error 'No Files' 'No files were provided.'; exit 1 }
if (-not (Show-Confirm 'Git Unstage' 'Unstage selected files?')) { exit 0 }
$unstaged = @()
foreach ($file in $Files) {
    $r = Invoke-Git $Directory @('restore', '--staged', $file)
    if ($r.ExitCode -eq 0) { $unstaged += $file }
    else {
        $r2 = Invoke-Git $Directory @('reset', $file)
        if ($r2.ExitCode -eq 0) { $unstaged += $file }
        else { Show-MessageBox 'Unstage Warning' "Failed to unstage: $file" 'Warning' }
    }
}
if ($unstaged.Count -gt 0) {
    Show-MessageBox 'Git Unstage Successful' "Unstaged the following files:`n$($unstaged -join "`n")"
} else {
    Show-MessageBox 'Nothing Unstaged' 'No files were successfully unstaged.' 'Warning'
}
