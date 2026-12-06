$ErrorActionPreference = 'Stop'
Write-Host 'Repair workflow revision: isolated-test-v2'
$ProgressPreference = 'SilentlyContinue'
# Final 73-manifest validation after resolving version-regex and portable-release edge cases.
# Final Checkver pass after correcting archive executable paths and pinning Winlestia to its Scoop-compatible release.
# Re-run after syncing the latest master documentation and OpenActi manifest.
$bucketPath = Join-Path $env:GITHUB_WORKSPACE 'bucket'
if (-not (Test-Path -LiteralPath $bucketPath -PathType Container)) { throw "Bucket directory not found: $bucketPath" }

$env:SCOOP = Join-Path $env:USERPROFILE 'SCOOP'
$env:SCOOP_HOME = Join-Path $env:SCOOP 'apps\scoop\current'
$env:SCOOP_GLOBAL = Join-Path $env:SystemDrive 'SCOOP'
$shimsPath = Join-Path $env:SCOOP 'shims'
if (-not (Get-Command 'scoop' -ErrorAction SilentlyContinue)) {
    Invoke-RestMethod 'https://raw.githubusercontent.com/ScoopInstaller/Install/master/install.ps1' | Invoke-Expression
}
if (Test-Path -LiteralPath $shimsPath -PathType Container) { $env:PATH = "$shimsPath;$env:PATH" }
if (-not (Get-Command 'scoop' -ErrorAction SilentlyContinue)) { throw 'Scoop installation failed.' }
& scoop config USE_EXTERNAL_7ZIP $true
if ($LASTEXITCODE -ne 0) { throw 'Could not configure external 7-Zip.' }

$autoupdatePath = Join-Path $env:SCOOP_HOME 'lib\autoupdate.ps1'
$checkverPath = Join-Path $env:SCOOP_HOME 'bin\checkver.ps1'
if (-not (Test-Path -LiteralPath $autoupdatePath -PathType Leaf)) { throw 'Scoop autoupdate.ps1 was not found.' }
if (-not (Test-Path -LiteralPath $checkverPath -PathType Leaf)) { throw 'Scoop checkver.ps1 was not found.' }
$diagnosticsPath = Join-Path $env:GITHUB_WORKSPACE '.github\scripts\checkver-diagnostics.ps1'
if (-not (Test-Path -LiteralPath $diagnosticsPath -PathType Leaf)) { throw 'Checkver diagnostics helper was not found.' }
. $diagnosticsPath
$source = [System.IO.File]::ReadAllText($autoupdatePath)

$oldBranch = @'
                } else {
                    # Arch-spec
                    $Manifest.architecture | Get-Member -MemberType NoteProperty | ForEach-Object {
'@
$newBranch = @'
                } elseif ($Manifest.architecture) {
                    # Arch-spec: no architecture means there are no architecture hashes to update.
                    $Manifest.architecture | Get-Member -MemberType NoteProperty | ForEach-Object {
'@
if (-not $source.Contains($oldBranch)) { throw 'Could not locate the expected Scoop architecture hash branch.' }
$source = $source.Replace($oldBranch, $newBranch)

$oldConfig = '    $hashmode = $config.mode'
$newConfig = @'
    if ($null -eq $config) {
        $config = [PSCustomObject]@{ mode = ''; url = ''; jp = ''; jsonpath = ''; find = ''; regex = ''; xpath = '' }
    }
    $hashmode = [string]$config.mode
'@
if (-not $source.Contains($oldConfig)) { throw 'Could not locate the expected Scoop null hash-config access.' }
$source = $source.Replace($oldConfig, $newConfig.TrimEnd())
$oldHashLine = "                        `$newHash = HashHelper -AppName `$AppName -Version `$Version -HashExtraction (arch_specific 'hash' `$Manifest.autoupdate `$arch) -URL `$newURL -Substitutions `$Substitutions"
$newHashLine = @'
                        if ([string]::IsNullOrWhiteSpace([string]$newURL)) { throw "Autoupdate URL resolved to empty for $AppName ($arch)." }
                        Write-Host "SCOOP_HASH_URL [$AppName][$arch] $newURL"
                        $newHash = HashHelper -AppName $AppName -Version $Version -HashExtraction (arch_specific 'hash' $Manifest.autoupdate $arch) -URL $newURL -Substitutions $Substitutions
                        $validHashes = @($newHash | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })
                        if ($validHashes.Count -eq 0) { throw "HashHelper returned no non-empty hash for $AppName ($arch). URL=$newURL; resultType=$(if ($null -eq $newHash) { 'null' } else { $newHash.GetType().FullName })" }
                        $newHash = $validHashes
'@
if (-not $source.Contains($oldHashLine)) { throw 'Could not locate the expected Scoop HashHelper call.' }
$source = $source.Replace($oldHashLine, $newHashLine.TrimEnd())
$oldPropertyLine = '    if (@($Property).Length -lt @($Value).Length) {'
$newPropertyLine = @'
    if ($null -eq $Property) {
        if ($null -ne $Value) {
            $Property = $Value
            $hasChanged = $true
        }
    } elseif (@($Property).Length -lt @($Value).Length) {
'@
if (-not $source.Contains($oldPropertyLine)) { throw 'Could not locate the Scoop PropertyHelper null-value branch.' }
$source = $source.Replace($oldPropertyLine, $newPropertyLine.TrimEnd())
$oldSetHashLine = '                        $Manifest.architecture.$arch.hash, $hasPropertyChanged = PropertyHelper -Property $Manifest.architecture.$arch.hash -Value $newHash'
$newSetHashLine = @'
                        $hashProperty = $Manifest.architecture.$arch.PSObject.Properties['hash']
                        if ($null -eq $hashProperty) {
                            $Manifest.architecture.$arch | Add-Member -MemberType NoteProperty -Name 'hash' -Value $newHash -Force
                            $hasPropertyChanged = $true
                        } else {
                            $Manifest.architecture.$arch.hash, $hasPropertyChanged = PropertyHelper -Property $hashProperty.Value -Value $newHash
                        }
'@
if (-not $source.Contains($oldSetHashLine)) { throw 'Could not locate Scoop missing-hash property assignment.' }
$source = $source.Replace($oldSetHashLine, $newSetHashLine.TrimEnd())
[System.IO.File]::WriteAllText($autoupdatePath, $source, [System.Text.UTF8Encoding]::new($false))
Write-Host 'Applied two runner-local Scoop compatibility guards.'

$names = @(
    'airdrop-bridge'
    'beaver-notes'
    'bloatynosy'
    'byr-client'
    'candle'
    'contextmenumgrplus'
    'easylpac'
    'ef-autosync'
    'ef-checksum-manager'
    'ef-commander'
    'ef-duplicate-files-manager'
    'ef-duplicate-mp3-finder'
    'ef-file-catalog'
    'ef-find'
    'ef-mailbox-manager'
    'ef-multi-file-renamer'
    'ef-process-manager'
    'ef-startup-manager'
    'ef-system-monitor'
    'ef-talk-scriber'
    'eric-amcacheparser'
    'eric-appcompatcacheparser'
    'eric-evtxecmd'
    'eric-iis-geolocate'
    'eric-mftecmd'
    'eric-pecmd'
    'eric-rbcmd'
    'eric-recentfilecacheparser'
    'eric-sqlecmd'
    'eric-sumecmd'
    'eric-timeline-explorer'
    'eric-wxtcmd'
    'fig'
    'foldersizeexplorer'
    'goldendict-ng'
    'golder'
    'gorequest'
    'hd2-font-maker'
    'kando'
    'kotae'
    'launchyqt'
    'motionduo'
    'my-quickstart-go'
    'nemorous'
    'netrix-desktop'
    'nomeiryoui'
    'nova-island'
    'nova'
    'numdeck'
    'omniget-openselena'
    'omniget-tomhowtf'
    'otool'
    'powershell-np'
    'quick-scan'
    'sukut'
    'sun-ray'
    'tangit'
    'tinywall-shirazadam'
    'unsloth'
    'videodown'
    'vovsoft-3d-box-maker'
    'vovsoft-bulk-barcode-generator'
    'vovsoft-contact-manager'
    'vovsoft-health-break-reminder'
    'vovsoft-keep-software-alive'
    'vovsoft-read-mode'
    'vovsoft-text-statistics-analyzer'
    'vovsoft-tree-notes'
    'vovsoft-vov-music-player'
    'vt-uploader-denis-anisimov'
    'windhawk-backup-manager'
    'WinIslands-JudeKwong'
    'winlestia'
)
$batch = Invoke-CheckverBatch -Names $names -BucketPath $bucketPath -CheckverPath $checkverPath
$passed = @($batch.Passed)
$skipped = @($batch.Skipped)
$failures = @($batch.Failures)

$report = [System.Collections.Generic.List[string]]::new()
$report.Add('Excavator 73-manifest isolated repair test')
$report.Add("Total requested: $($batch.Total)")
$report.Add("Passed Checkver invocation: $($passed.Count)")
$report.Add("Skipped (no checkver): $($skipped.Count)")
$report.Add("Failed: $($failures.Count)")
$report.Add('')
$report.Add('FAILED:')
foreach ($failure in $failures) {
    $httpLabel = if ($null -ne $failure.HttpStatus) { "HTTP $($failure.HttpStatus)" } else { 'No HTTP status' }
    $report.Add("$($failure.Name) :: $($failure.Classification) :: $httpLabel")
    $report.Add($failure.Details)
    $report.Add('')
}
$report.Add('PASSED:')
foreach ($item in $passed) { $report.Add("- $item") }
$report.Add('')
$report.Add('SKIPPED:')
foreach ($item in $skipped) { $report.Add("- $item") }

$reportPath = Join-Path $env:RUNNER_TEMP 'excavator-73-repair-report.txt'
[System.IO.File]::WriteAllText($reportPath, ($report -join [Environment]::NewLine), [System.Text.UTF8Encoding]::new($false))

$jsonPath = Join-Path $env:RUNNER_TEMP 'excavator-73-repair-report.json'
$failureJson = ConvertTo-Json -InputObject ([object[]]$failures) -Depth 10
[System.IO.File]::WriteAllText($jsonPath, $failureJson, [System.Text.UTF8Encoding]::new($false))

$patchPath = Join-Path $env:RUNNER_TEMP 'excavator-73-manifest-diff.patch'
git diff -- bucket | Out-File -LiteralPath $patchPath -Encoding utf8
$summary = [System.Collections.Generic.List[string]]::new()
$summary.Add('## Isolated Excavator repair test')
$summary.Add("- Requested manifests: $($batch.Total)")
$summary.Add("- Passed: $($passed.Count)")
$summary.Add("- Skipped: $($skipped.Count)")
$summary.Add("- Failed: $($failures.Count)")
$summary.Add('- Full multi-line diagnostics are available in the repair report artifact.')
$summary.Add('- No changes were pushed or committed by this workflow.')
if ($failures.Count -gt 0) {
    $summary.Add('')
    $summary.Add('### Failures')
    foreach ($failure in $failures) {
        $httpLabel = if ($null -ne $failure.HttpStatus) { "HTTP $($failure.HttpStatus)" } else { 'No HTTP status' }
        $summary.Add("- **$($failure.Name)** - $($failure.Classification), $httpLabel. $($failure.SuggestedAction)")
    }
}
Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY -Value ($summary -join [Environment]::NewLine)

Write-Host "Repair test finished. Passed=$($passed.Count); Skipped=$($skipped.Count); Failed=$($failures.Count)."
Assert-CheckverBatchSucceeded -Result $batch
