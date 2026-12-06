$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path $PSScriptRoot -Parent
$manifestPath = Join-Path $repoRoot 'bucket\mumuplayer.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json -ErrorAction Stop
$scriptText = @($manifest.pre_install) -join [Environment]::NewLine
$postUninstallText = @($manifest.post_uninstall) -join [Environment]::NewLine

function Assert([bool]$Condition, [string]$Message) {
    if (-not $Condition) {
        throw $Message
    }
}

function Assert-PowerShellSyntax([string]$Text, [string]$Name) {
    $tokens = $null
    $parseErrors = $null
    [System.Management.Automation.Language.Parser]::ParseInput(
        $Text,
        [ref]$tokens,
        [ref]$parseErrors
    ) | Out-Null

    if ($parseErrors.Count -gt 0) {
        $parseErrors | ForEach-Object { Write-Error $_.Message }
        throw "$Name PowerShell script has syntax errors."
    }
}

Assert-PowerShellSyntax $scriptText 'MuMuPlayer pre_install'
Assert-PowerShellSyntax $postUninstallText 'MuMuPlayer post_uninstall'

foreach ($persistName in @('configs', 'vms', 'nx_device')) {
    Assert (@($manifest.persist) -contains $persistName) "Manifest must persist '$persistName'."
}

Assert ($manifest.shortcuts.Count -gt 0) 'Manifest must define a Start Menu shortcut.'
$shortcutTarget = [string]$manifest.shortcuts[0][0]
Assert (-not [string]::IsNullOrWhiteSpace($shortcutTarget)) 'Shortcut target must not be empty.'

$mainExeMatch = [regex]::Match(
    $scriptText,
    '\$mainExe\s*=\s*Join-Path\s+\$dir\s+"(?<path>[^"]+)"'
)
Assert $mainExeMatch.Success 'pre_install must identify the executable created by the installer.'

$installerTarget = $mainExeMatch.Groups['path'].Value.Replace('\\', '\').Replace('/', '\')
$shortcutTarget = $shortcutTarget.Replace('\\', '\').Replace('/', '\')
Assert ($shortcutTarget -ieq $installerTarget) "Shortcut target '$shortcutTarget' must match the executable created by pre_install ('$installerTarget')."

foreach ($requiredText in @(
    'cache_path',
    'install_prepare',
    'commit',
    'Start-Process',
    'Test-Path $mainExe',
    'finally {',
    'Remove-Item -LiteralPath $stagingDir'
)) {
    Assert ($scriptText.Contains($requiredText)) "pre_install is missing expected installer handling: $requiredText"
}

Write-Host 'MuMuPlayer manifest regression checks passed.'
