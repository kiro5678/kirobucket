$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$env:SCOOP = Join-Path $env:RUNNER_TEMP 'flick-bitchord-scoop'
[Environment]::SetEnvironmentVariable('SCOOP', $env:SCOOP, 'User')
New-Item -ItemType Directory -Path $env:SCOOP -Force | Out-Null
$shimPath = Join-Path $env:SCOOP 'shims'
New-Item -ItemType Directory -Path $shimPath -Force | Out-Null
$shimPath | Add-Content -LiteralPath $env:GITHUB_PATH
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
Invoke-RestMethod -Uri 'https://get.scoop.sh' | Invoke-Expression
if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) { throw 'Scoop bootstrap failed.' }

scoop config aria2-enabled false
if ($LASTEXITCODE -ne 0) { throw 'Could not disable aria2.' }
scoop install 7zip
if ($LASTEXITCODE -ne 0) { throw 'Could not install 7-Zip.' }

$checkver = Join-Path $env:SCOOP 'apps\scoop\current\bin\checkver.ps1'
$manifestNames = @('flick', 'bitchord-pc')

foreach ($name in $manifestNames) {
    $manifestPath = Join-Path $env:GITHUB_WORKSPACE "bucket\$name.json"
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Manifest is missing: $manifestPath"
    }

    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json -AsHashtable
    Write-Host "Checking upstream version: $name"
    & $checkver -App $manifestPath -ThrowError
    if (-not $?) { throw "Scoop checkver failed for $name." }

    $testManifest = Join-Path $env:RUNNER_TEMP "$name-autoupdate.json"
    $test = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json -AsHashtable
    $test.version = '0.0.1'
    foreach ($arch in $test.architecture.Keys) {
        $test.architecture[$arch].hash = '0' * 64
    }
    $test | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $testManifest -Encoding utf8

    Write-Host "Testing autoupdate: $name"
    & $checkver -App $testManifest -Update -ThrowError
    if (-not $?) { throw "Scoop autoupdate failed for $name." }
    $updated = Get-Content -LiteralPath $testManifest -Raw | ConvertFrom-Json -AsHashtable
    if ($updated.version -eq '0.0.1') { throw "$name autoupdate did not update its version." }
    foreach ($arch in $updated.architecture.Keys) {
        $entry = $updated.architecture[$arch]
        if ($entry.hash -notmatch '^[a-fA-F0-9]{64}$' -or $entry.hash -eq ('0' * 64)) {
            throw "$name autoupdate did not produce a real SHA-256."
        }
        if ($entry.url -match '\$version|\$matchVersion') {
            throw "$name autoupdate left unresolved URL placeholders: $($entry.url)"
        }
    }
    Write-Host "PASS: $name checkver and autoupdate -> $($updated.version)"
}

foreach ($name in $manifestNames) {
    $manifestPath = Join-Path $env:GITHUB_WORKSPACE "bucket\$name.json"
    Write-Host "Scoop install $name"
    scoop install $manifestPath
    if ($LASTEXITCODE -ne 0) { throw "Scoop install failed for $name." }

    $prefix = (& scoop prefix $name | Out-String).Trim()
    if (-not (Test-Path -LiteralPath $prefix -PathType Container)) {
        throw "Scoop prefix is missing for $name."
    }

    $expectedExe = if ($name -eq 'flick') { 'flick.exe' } else { 'BitChord.exe' }
    $exe = Join-Path $prefix $expectedExe
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
        $files = @(Get-ChildItem -LiteralPath $prefix -File -Recurse -Force |
            ForEach-Object { [IO.Path]::GetRelativePath($prefix, $_.FullName) })
        throw "$name main executable is missing. Installed files: $($files -join '; ')"
    }

    $shortcutName = if ($name -eq 'flick') { 'Flick.lnk' } else { 'BitChord.lnk' }
    $shortcut = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Scoop Apps\$shortcutName"
    if (-not (Test-Path -LiteralPath $shortcut -PathType Leaf)) {
        throw "$name Start Menu shortcut is missing: $shortcut"
    }

    if ($name -eq 'bitchord-pc') {
        if (Test-Path -LiteralPath (Join-Path $prefix '$PLUGINSDIR')) {
            throw 'BitChord NSIS staging folder remains after second-stage extraction.'
        }
        if (-not (Test-Path -LiteralPath (Join-Path $prefix 'resources\app.asar') -PathType Leaf)) {
            throw 'BitChord resources\app.asar is missing after second-stage extraction.'
        }
    }

    Write-Host "PASS: $name installed under $prefix with executable and shortcut."
}

foreach ($name in @('bitchord-pc', 'flick')) {
    scoop uninstall $name
    if ($LASTEXITCODE -ne 0) { throw "Scoop uninstall failed for $name." }
    if (Test-Path -LiteralPath (Join-Path $env:SCOOP "apps\$name\current")) {
        throw "Scoop current directory remains after uninstall: $name"
    }
}

@(
    'PASS: Flick installed from its official ZIP with the expected executable and shortcut.'
    'PASS: BitChord installed from its official setup and embedded app-64.7z payload.'
    'PASS: Both packages passed checkver and autoupdate validation.'
    'PASS: Both shortcuts were created and both apps were uninstalled.'
    'Neither application was launched during this test.'
) | Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY
