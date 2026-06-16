Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName Microsoft.VisualBasic

function Show-MessageBox($title, $message, $icon = 'Information') {
    [System.Windows.Forms.MessageBox]::Show($message, $title, [System.Windows.Forms.MessageBoxButtons]::OK, $icon) | Out-Null
}

function Show-Error($title, $message) {
    Show-MessageBox $title $message 'Error'
    exit 1
}

function Show-Confirm($title, $message) {
    return [System.Windows.Forms.MessageBox]::Show($message, $title,
        [System.Windows.Forms.MessageBoxButtons]::YesNo, 'Question') -eq 'Yes'
}

function Show-InputBox($title, $prompt) {
    return [Microsoft.VisualBasic.Interaction]::InputBox($prompt, $title, '')
}

function Show-TextBox($title, $text) {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $title
    $form.Size = New-Object System.Drawing.Size(700, 500)
    $form.StartPosition = 'CenterScreen'

    $textBox = New-Object System.Windows.Forms.TextBox
    $textBox.Multiline = $true
    $textBox.ScrollBars = 'Both'
    $textBox.ReadOnly = $true
    $textBox.Text = $text
    $textBox.Dock = 'Fill'
    $textBox.Font = New-Object System.Drawing.Font('Consolas', 9)

    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = 'Close'
    $btn.Dock = 'Bottom'
    $btn.Add_Click({ $form.Close() })

    $form.Controls.Add($textBox)
    $form.Controls.Add($btn)
    $form.ShowDialog() | Out-Null
}

function Show-ListBox($title, $prompt, $items) {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $title
    $form.Size = New-Object System.Drawing.Size(500, 400)
    $form.StartPosition = 'CenterScreen'

    $label = New-Object System.Windows.Forms.Label
    $label.Text = $prompt
    $label.Dock = 'Top'
    $label.Height = 30

    $listBox = New-Object System.Windows.Forms.ListBox
    $listBox.Items.AddRange($items)
    $listBox.Dock = 'Fill'

    $btnOk = New-Object System.Windows.Forms.Button
    $btnOk.Text = 'OK'
    $btnOk.Dock = 'Right'
    $btnOk.Width = 80
    $btnOk.Add_Click({ $form.Tag = $listBox.SelectedItem; $form.Close() })

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = 'Cancel'
    $btnCancel.Dock = 'Right'
    $btnCancel.Width = 80
    $btnCancel.Add_Click({ $form.Close() })

    $bottomPanel = New-Object System.Windows.Forms.Panel
    $bottomPanel.Height = 40
    $bottomPanel.Dock = 'Bottom'
    $bottomPanel.Controls.Add($btnOk)
    $bottomPanel.Controls.Add($btnCancel)

    $form.Controls.Add($listBox)
    $form.Controls.Add($label)
    $form.Controls.Add($bottomPanel)
    $form.ShowDialog() | Out-Null
    return $form.Tag
}

function Test-IsGitRepo($dir) {
    return Test-Path (Join-Path $dir '.git')
}

function Get-GitRepoRoot($path) {
    $dir = if (Test-Path -PathType Leaf $path) { Split-Path $path -Parent } else { $path }
    $dir = Resolve-Path $dir
    while ($dir) {
        if (Test-Path (Join-Path $dir '.git')) { return $dir }
        $parent = Split-Path $dir -Parent
        if ($parent -eq $dir) { break }
        $dir = $parent
    }
    return $null
}

function Invoke-Git($repoRoot, $arguments) {
    $output = & git -C $repoRoot @arguments 2>&1
    $exitCode = $LASTEXITCODE
    return @{ Output = $output; ExitCode = $exitCode }
}

function Assert-IsGitRepo($dir) {
    if (-not (Test-IsGitRepo $dir)) {
        Show-Error 'Not a Git Repository' "The folder '$dir' is not a Git repository."
    }
}

function Assert-CommandAvailable($cmd) {
    $found = Get-Command $cmd -ErrorAction SilentlyContinue
    if (-not $found) {
        Show-Error 'Missing Dependency' "Command '$cmd' is not available.`nInstall Git for Windows: https://git-scm.com"
    }
}

function Get-SelectedFiles {
    $files = $env:GitSelectedFiles
    if ($files) { return $files -split '`n' }
    return @()
}

Export-ModuleMember -Function Show-MessageBox, Show-Error, Show-Confirm, Show-InputBox,
    Show-TextBox, Show-ListBox, Test-IsGitRepo, Get-GitRepoRoot, Invoke-Git,
    Assert-IsGitRepo, Assert-CommandAvailable, Get-SelectedFiles
