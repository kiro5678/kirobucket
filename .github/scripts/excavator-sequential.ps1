$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$bucketPath = Join-Path $env:GITHUB_WORKSPACE 'bucket'
if (-not (Test-Path -LiteralPath $bucketPath -PathType Container)) {
    throw "Scoop bucket directory not found: $bucketPath"
}

# Use the same official Scoop installation locations as ScoopInstaller/GithubActions.
$env:SCOOP = Join-Path $env:USERPROFILE 'SCOOP'
$env:SCOOP_HOME = Join-Path $env:SCOOP 'apps\scoop\current'
$env:SCOOP_GLOBAL = Join-Path $env:SystemDrive 'SCOOP'
$shimsPath = Join-Path $env:SCOOP 'shims'

if (-not (Get-Command 'scoop' -ErrorAction SilentlyContinue)) {
    Invoke-RestMethod 'https://raw.githubusercontent.com/ScoopInstaller/Install/master/install.ps1' |
        Invoke-Expression
}

if (Test-Path -LiteralPath $shimsPath -PathType Container) {
    $env:PATH = "$shimsPath;$env:PATH"
}

if (-not (Get-Command 'scoop' -ErrorAction SilentlyContinue)) {
    throw 'The official Scoop installer completed but the scoop command is unavailable.'
}

& scoop config USE_EXTERNAL_7ZIP $true
if ($LASTEXITCODE -ne 0) {
    throw 'Could not configure Scoop to use the runner 7-Zip installation.'
}

$checkverPath = Join-Path $env:SCOOP_HOME 'bin\checkver.ps1'
if (-not (Test-Path -LiteralPath $checkverPath -PathType Leaf)) {
    throw "Official Scoop Checkver script not found: $checkverPath"
}

if ([string]::IsNullOrWhiteSpace($env:SCOOP_GH_TOKEN)) {
    throw 'SCOOP_GH_TOKEN is empty. Configure CHECKVER_GITHUB_TOKEN or allow the workflow GITHUB_TOKEN fallback.'
}

$requestedNames = @(
    [string]$env:MANIFEST_FILTER -split '[,;\r\n]+' |
        ForEach-Object { $_.Trim() } |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
)

if ($requestedNames.Count -gt 0) {
    $manifestFiles = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
    foreach ($name in $requestedNames) {
        if ($name -notmatch '^[A-Za-z0-9][A-Za-z0-9._+-]*$') {
            throw "Invalid manifest name '$name'. Supply names without paths or .json extensions."
        }

        $path = Join-Path $bucketPath "$name.json"
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Requested manifest does not exist: bucket/$name.json"
        }
        $manifestFiles.Add((Get-Item -LiteralPath $path))
    }
    $manifestFiles = @($manifestFiles | Sort-Object FullName -Unique)
} else {
    $manifestFiles = @(
        Get-ChildItem -LiteralPath $bucketPath -Filter '*.json' -File |
            Sort-Object Name
    )
}

$scheduleCron = [string]$env:SCHEDULE_CRON
if (-not [string]::IsNullOrWhiteSpace($scheduleCron)) {
    $scheduleShards = @{
        '20 0,4,8,12,16,20 * * *' = 0
        '50 0,4,8,12,16,20 * * *' = 1
        '20 1,5,9,13,17,21 * * *' = 2
        '50 1,5,9,13,17,21 * * *' = 3
        '20 2,6,10,14,18,22 * * *' = 4
        '50 2,6,10,14,18,22 * * *' = 5
        '20 3,7,11,15,19,23 * * *' = 6
        '50 3,7,11,15,19,23 * * *' = 7
        'manual' = 0
    }
    if (-not $scheduleShards.ContainsKey($scheduleCron)) {
        throw "Unknown Excavator schedule '$scheduleCron'; refusing to run an unsharded full scan."
    }

    $shardIndex = [int]$scheduleShards[$scheduleCron]
    $shardCount = 8
    $sha256 = [System.Security.Cryptography.SHA256]::Create()
    try {
        $shardFiles = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
        foreach ($manifestFile in $manifestFiles) {
            $nameBytes = [System.Text.Encoding]::UTF8.GetBytes($manifestFile.BaseName.ToLowerInvariant())
            $digest = $sha256.ComputeHash($nameBytes)
            if (($digest[0] % $shardCount) -eq $shardIndex) {
                $shardFiles.Add($manifestFile)
            }
        }
        $manifestFiles = @($shardFiles | Sort-Object Name)
    } finally {
        $sha256.Dispose()
    }

    Write-Host "Scan shard $($shardIndex + 1)/$shardCount selected $($manifestFiles.Count) manifest(s) from the full bucket."
}

Write-Host "Sequential Scoop Checkver scan: $($manifestFiles.Count) manifest file(s)."
Write-Host 'Each manifest is checked in a separate official Checkver invocation to avoid parallel GitHub request bursts.'

$checked = 0
$skipped = 0
$invocationErrors = 0

foreach ($manifestFile in $manifestFiles) {
    $appName = $manifestFile.BaseName

    $temporaryHashBootstrap = $false
    $originalManifestContent = $null
    $temporaryHashSentinel = ('0' * 64)

    try {
        $originalManifestContent = Get-Content -LiteralPath $manifestFile.FullName -Raw -Encoding utf8
        $manifest = $originalManifestContent | ConvertFrom-Json -ErrorAction Stop

        if (-not $manifest.checkver) {
            $skipped++
            continue
        }

        # Scoop's upstream autoupdate.ps1 assumes that a manifest without a root
        # hash has an architecture object. Global manifests with neither property
        # otherwise fail inside Get-Member. Bootstrap a temporary root hash and
        # a download-based hash extractor; restore the exact original file unless
        # Checkver successfully replaces the sentinel with a real SHA-256 hash.
        $hasRootHash = $null -ne $manifest.PSObject.Properties['hash']
        $hasArchitecture = $null -ne $manifest.PSObject.Properties['architecture']
        if (-not $hasRootHash -and -not $hasArchitecture -and $manifest.autoupdate -and $manifest.autoupdate.url) {
            $rootOpening = [regex]::Match($originalManifestContent, '^\s*\{')
            $autoupdateOpening = [regex]::Match($originalManifestContent, '(?i)"autoupdate"\s*:\s*\{')
            if (-not $rootOpening.Success -or -not $autoupdateOpening.Success) {
                throw "Could not prepare a temporary hash bootstrap for bucket/$appName.json."
            }

            $workingManifestContent = $originalManifestContent.Insert(
                $rootOpening.Index + $rootOpening.Length,
                ([Environment]::NewLine + '    "hash": "' + $temporaryHashSentinel + '",')
            )

            if ($null -eq $manifest.autoupdate.PSObject.Properties['hash']) {
                $autoupdateOpening = [regex]::Match($workingManifestContent, '(?i)"autoupdate"\s*:\s*\{')
                $workingManifestContent = $workingManifestContent.Insert(
                    $autoupdateOpening.Index + $autoupdateOpening.Length,
                    ([Environment]::NewLine + '        "hash": { "mode": "download" },')
                )
            }

            [System.IO.File]::WriteAllText(
                $manifestFile.FullName,
                $workingManifestContent,
                [System.Text.UTF8Encoding]::new($false)
            )
            $temporaryHashBootstrap = $true
        }

        $checked++
        Write-Host ''
        Write-Host "========== Checkver: $appName =========="

        $checkOutput = @(
            & $checkverPath -App $appName -Dir $bucketPath -Update -SkipUpdated -ThrowError *>&1
        )
        foreach ($line in $checkOutput) {
            Write-Output ([string]$line)
        }

        $diagnostics = ($checkOutput | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
        if ($diagnostics -match '(?i)abuse detection|secondary rate.?limit|API rate limit exceeded|rate limit exceeded|too many requests|status code.*\b(?:403|429)\b|remote server returned an error: \((?:403|429)\)') {
            Write-Warning "$appName encountered a GitHub rate-limit response. Pausing for 90 seconds before the next manifest."
            Start-Sleep -Seconds 90
        } else {
            Start-Sleep -Milliseconds 1200
        }
    } catch {
        $invocationErrors++
        $message = $_.Exception.Message -replace '[\r\n]+', ' '
        Write-Output "ERROR Could not update $($appName), sequential Checkver invocation failed: $message"

        if ($message -match '(?i)abuse detection|secondary rate.?limit|API rate limit exceeded|rate limit exceeded|too many requests|status code.*\b(?:403|429)\b') {
            Write-Warning "$appName triggered a rate-limit response. Pausing for 90 seconds before the next manifest."
            Start-Sleep -Seconds 90
        } else {
            Start-Sleep -Milliseconds 1200
        }
    } finally {
        if ($temporaryHashBootstrap) {
            $restoreOriginal = $true
            try {
                $afterCheckver = Get-Content -LiteralPath $manifestFile.FullName -Raw -Encoding utf8 |
                    ConvertFrom-Json -ErrorAction Stop
                if ([string]$afterCheckver.hash -ne $temporaryHashSentinel) {
                    $restoreOriginal = $false
                }
            } catch {
                $restoreOriginal = $true
            }

            if ($restoreOriginal) {
                [System.IO.File]::WriteAllText(
                    $manifestFile.FullName,
                    $originalManifestContent,
                    [System.Text.UTF8Encoding]::new($false)
                )
            }
        }
    }
}

Write-Host ''
Write-Host "Checkver scan completed. Checked: $checked; skipped (no checkver): $skipped; invocation errors: $invocationErrors."

# Commit only manifest changes made by Checkver. The checkout token is used for Git push;
# SCOOP_GH_TOKEN is reserved for upstream Checkver/download requests.
git config user.name 'github-actions[bot]'
if ($LASTEXITCODE -ne 0) { throw 'Could not configure the Git commit author name.' }
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
if ($LASTEXITCODE -ne 0) { throw 'Could not configure the Git commit author email.' }

git add -- bucket
if ($LASTEXITCODE -ne 0) { throw 'Could not stage updated Scoop manifests.' }

git diff --cached --quiet
$diffExit = $LASTEXITCODE
if ($diffExit -eq 0) {
    Write-Host 'No manifest changes to commit.'
    exit 0
}
if ($diffExit -ne 1) {
    throw "git diff --cached failed with exit code $diffExit."
}

$updatedFiles = @(git diff --cached --name-only -- bucket)
$updatedCount = $updatedFiles.Count
git commit -m "chore: update $updatedCount Scoop manifest(s)"
if ($LASTEXITCODE -ne 0) { throw 'Could not commit updated Scoop manifests.' }

git fetch origin master
if ($LASTEXITCODE -ne 0) { throw 'Could not fetch the latest master before pushing Excavator updates.' }

git rebase origin/master
if ($LASTEXITCODE -ne 0) {
    git rebase --abort 2>$null
    throw 'Could not rebase Excavator manifest updates onto the latest master. No updates were pushed.'
}

git push origin HEAD:master
if ($LASTEXITCODE -ne 0) {
    throw 'Could not push Excavator manifest updates to master.'
}

# GITHUB_TOKEN pushes do not automatically start other workflows. Explicitly dispatch
# the normal manifest validation pipeline for the exact manifests updated by Checkver.
$apiRoot = "https://api.github.com/repos/$env:GITHUB_REPOSITORY"
$apiHeaders = @{
    Accept = 'application/vnd.github+json'
    Authorization = "Bearer $env:GITHUB_TOKEN"
    'X-GitHub-Api-Version' = '2022-11-28'
    'User-Agent' = 'kirobucket-excavator'
}
$dispatchPayload = @{
    ref = 'master'
    inputs = @{
        manifest = ($updatedFiles -join ',')
        force_update = 'true'
    }
} | ConvertTo-Json -Depth 5 -Compress

Invoke-RestMethod -Method Post -Uri "$apiRoot/actions/workflows/manifest-pipeline.yml/dispatches" -Headers $apiHeaders -ContentType 'application/json' -Body $dispatchPayload -TimeoutSec 30 -ErrorAction Stop | Out-Null

Write-Host "Pushed $updatedCount updated manifest(s) to master and dispatched Manifest Pipeline."
