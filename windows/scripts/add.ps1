param([string]$Directory, [string[]]$Files)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\lib\git-helpers.psm1" -Force
Assert-CommandAvailable git
Assert-IsGitRepo $Directory
if ($Files.Count -eq 0) { Show-Error 'No Files' 'No files were provided.'; exit 1 }
if (-not (Show-Confirm 'Git Add' 'Add selected files to staging?')) { exit 0 }
$added = @()
foreach ($file in $Files) {
    if ($file -match '[\$`|;&]') { Show-Error 'Invalid File Path' "Invalid file path detected:`n$file"; exit 1 }
    $rel = if ($file -like '\\*\*') { $file } else { Resolve-Path $file -Relative -RelativeBasePath $Directory }
    $r = Invoke-Git $Directory @('add', $file)
    if ($r.ExitCode -eq 0) { $added += $file } else {
        Show-MessageBox 'Add Warning' "Failed to add: $file" 'Warning'
    }
}
if ($added.Count -gt 0) {
    Show-MessageBox 'Git Add Successful' "Staged the following files:`n$($added -join "`n")"
} else {
    Show-MessageBox 'Nothing Added' 'No files were successfully added.' 'Warning'
}
