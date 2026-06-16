param([switch]$SystemWide)
if ($SystemWide) { $base = 'HKCR:\' } else { $base = 'HKCU:\Software\Classes\' }

$keys = @(
    'Directory\Background\shell\git_init',
    'Directory\Background\shell\git_clone',
    'Directory\Background\shell\git_status',
    'Directory\Background\shell\git_log',
    'Directory\Background\shell\git_fetch',
    'Directory\Background\shell\git_pull',
    'Directory\Background\shell\git_push',
    'Directory\Background\shell\git_uninit',
    'Directory\Background\shell\git_unpull',
    'Directory\Background\shell\git_unpush',
    'Directory\shell\git_init',
    'Directory\shell\git_clone',
    'Directory\shell\git_status',
    'Directory\shell\git_log',
    'Directory\shell\git_fetch',
    'Directory\shell\git_pull',
    'Directory\shell\git_push',
    'Directory\shell\git_uninit',
    'Directory\shell\git_unpull',
    'Directory\shell\git_unpush',
    'Directory\shell\git_branch',
    'Directory\shell\git_unclone',
    'Directory\shell\git_add',
    'Directory\shell\git_commit',
    'Directory\shell\git_reset',
    'Directory\shell\git_unadd',
    'Directory\shell\git_uncommit',
    '*\shell\git_add',
    '*\shell\git_commit',
    '*\shell\git_reset',
    '*\shell\git_unadd',
    '*\shell\git_uncommit'
)

$removed = 0
foreach ($key in $keys) {
    $fullPath = "$base$key"
    if (Test-Path -LiteralPath $fullPath) {
        Remove-Item -LiteralPath $fullPath -Recurse -Force
        $removed++
    }
}

if ($removed -gt 0) {
    Write-Host "[INFO] Removed $removed Git context menu entries."
} else {
    Write-Host "[INFO] No Git context menu entries found."
}
