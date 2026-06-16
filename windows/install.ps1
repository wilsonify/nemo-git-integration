param([switch]$SystemWide)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$scriptsPath = Join-Path (Resolve-Path "$scriptDir\..") 'windows\scripts'

if (-not (Test-Path $scriptsPath)) { Write-Host "[ERROR] Scripts directory not found: $scriptsPath"; exit 1 }

$gitExists = Get-Command git -ErrorAction SilentlyContinue
if (-not $gitExists) {
    Write-Warning 'Git for Windows was not found. Install from https://git-scm.com'
    Start-Process 'https://git-scm.com'
    exit 1
}

if ($SystemWide) { $regBase = 'HKCR' } else { $regBase = 'HKEY_CURRENT_USER\Software\Classes' }

# Build a .reg file for reliable importing
$regContent = @"
Windows Registry Editor Version 5.00

; nemo-git-integration - Windows File Explorer context menu entries
"@

function Add-RegEntry($keyPath, $name, $command) {
    $fullPath = "$regBase\$keyPath"
    $script:regContent += "`n`n[$fullPath]"
    $script:regContent += "`n@=`"$name`""
    $script:regContent += "`n`n[$fullPath\command]"
    $cmdEscaped = $command -replace '\\', '\\' -replace '"', '""'
    $script:regContent += "`n@=`"$cmdEscaped`""
}

$dirOps = @(
    @{Name='Git Init';      Key='git_init';      Script='init.ps1'},
    @{Name='Git Clone';     Key='git_clone';     Script='clone.ps1'},
    @{Name='Git Status';    Key='git_status';    Script='status.ps1'},
    @{Name='Git Log';       Key='git_log';       Script='log.ps1'},
    @{Name='Git Fetch';     Key='git_fetch';     Script='fetch.ps1'},
    @{Name='Git Pull';      Key='git_pull';      Script='pull.ps1'},
    @{Name='Git Push';      Key='git_push';      Script='push.ps1'},
    @{Name='Git Uninit';    Key='git_uninit';    Script='uninit.ps1'},
    @{Name='Git Unpull';    Key='git_unpull';    Script='unpull.ps1'},
    @{Name='Git Unpush';    Key='git_unpush';    Script='unpush.ps1'}
)

foreach ($op in $dirOps) {
    $cmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$scriptsPath\$($op.Script)`" `"%V`""
    Add-RegEntry "Directory\Background\shell\$($op.Key)" $op.Name $cmd
    $cmd2 = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$scriptsPath\$($op.Script)`" `"%1`""
    Add-RegEntry "Directory\shell\$($op.Key)" $op.Name $cmd2
}

$branchCmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$scriptsPath\branch.ps1`" `"%1`""
Add-RegEntry "Directory\shell\git_branch" 'Git Branch' $branchCmd

$uncloneCmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$scriptsPath\unclone.ps1`" `"%1`""
Add-RegEntry "Directory\shell\git_unclone" 'Git Unclone' $uncloneCmd

$fileOps = @(
    @{Name='Git Add';       Key='git_add';      Script='add.ps1'},
    @{Name='Git Commit';    Key='git_commit';   Script='commit.ps1'},
    @{Name='Git Reset';     Key='git_reset';    Script='reset.ps1'},
    @{Name='Git Unstage';   Key='git_unadd';    Script='unadd.ps1'},
    @{Name='Git Uncommit';  Key='git_uncommit'; Script='uncommit.ps1'}
)

foreach ($op in $fileOps) {
    $cmd = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$scriptsPath\$($op.Script)`" `"%W`" `"%*`""
    Add-RegEntry "*\shell\$($op.Key)" $op.Name $cmd
    $cmd2 = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$scriptsPath\$($op.Script)`" `"%1`" `"%*`""
    Add-RegEntry "Directory\shell\$($op.Key)" $op.Name $cmd2
}

$regFile = Join-Path $env:TEMP 'nemo-git-integration-install.reg'
$regContent | Out-File -FilePath $regFile -Encoding ASCII
Write-Host "[INFO] Registry file created: $regFile"
Write-Host "[INFO] Importing registry entries..."

$null = cmd /c "reg import `"$regFile`" 2>nul"
if ($LASTEXITCODE -eq 0) {
    Write-Host "[INFO] Installed Git context menu entries for Windows File Explorer."
} else {
    Write-Host "[ERROR] Failed to import registry entries. Try running as Administrator or import $regFile manually."
    exit 1
}
