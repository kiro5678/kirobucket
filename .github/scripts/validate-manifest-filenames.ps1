[CmdletBinding()]
param(
    [string]$BucketPath
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($BucketPath)) {
    $repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
    $BucketPath = Join-Path $repoRoot 'bucket'
}

if (-not (Test-Path -LiteralPath $BucketPath -PathType Container)) {
    throw "Scoop bucket directory does not exist: $BucketPath"
}

$bucketRoot = (Resolve-Path -LiteralPath $BucketPath -ErrorAction Stop).Path
$bucketPrefix = $bucketRoot
if (-not $bucketPrefix.EndsWith([string][System.IO.Path]::DirectorySeparatorChar)) {
    $bucketPrefix += [System.IO.Path]::DirectorySeparatorChar
}

$manifestFiles = @(
    Get-ChildItem -LiteralPath $bucketRoot -File -Recurse -Force -ErrorAction Stop |
        Where-Object { $_.Extension -ieq '.json' }
)

$violations = @(
    $manifestFiles | Where-Object {
        $_.Name -cne $_.Name.ToLowerInvariant()
    }
)

if ($violations.Count -gt 0) {
    foreach ($file in $violations) {
        $relativePath = $file.FullName.Substring($bucketPrefix.Length).Replace('\', '/')
        $expectedName = $file.Name.ToLowerInvariant()
        Write-Host "::error file=bucket/$relativePath::Manifest filenames must be lowercase. Rename '$($file.Name)' to '$expectedName'."
    }

    throw "Manifest filename policy failed: $($violations.Count) manifest filename(s) contain uppercase letters."
}

Write-Host "PASS: all $($manifestFiles.Count) Scoop manifest filenames under '$bucketRoot' are lowercase."
