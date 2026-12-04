$ErrorActionPreference = 'Stop'
$script:assertionCount = 0

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptRoot 'checkver-diagnostics.ps1')

function Assert-Test {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "TEST FAILED: $Message" }
    $script:assertionCount++
    Write-Host "PASS: $Message"
}

function New-FakeErrorRecord {
    param(
        [int]$StatusCode,
        [string]$Message,
        [hashtable]$Headers = @{},
        [string]$Stack = ("Test stack line one" + [Environment]::NewLine + "Test stack line two")
    )

    $response = [pscustomobject]@{
        StatusCode = $StatusCode
        Headers = $Headers
        Content = $null
    }
    $exception = [System.Exception]::new($Message)
    $exception | Add-Member -MemberType NoteProperty -Name Response -Value $response
    return [pscustomobject]@{
        Exception = $exception
        ScriptStackTrace = $Stack
        InvocationInfo = $null
        ErrorDetails = $null
    }
}

$nl = [Environment]::NewLine
$resetEpoch = [DateTimeOffset]::UtcNow.AddMinutes(5).ToUnixTimeSeconds()
$rateError = New-FakeErrorRecord -StatusCode 403 -Message ("API rate limit exceeded" + $nl + "Please retry later.") -Headers @{
    'X-RateLimit-Remaining' = '0'
    'X-RateLimit-Reset' = [string]$resetEpoch
}
$rateInfo = Get-CheckverFailureInfo -ErrorRecord $rateError
Assert-Test ($rateInfo.Classification -eq 'RateLimit') '403 with exhausted X-RateLimit-Remaining is classified as RateLimit'
Assert-Test ($rateInfo.HttpStatus -eq 403) 'HTTP status is extracted from the exception response'
Assert-Test ($rateInfo.RateLimitDelaySeconds -gt 0) 'X-RateLimit-Reset produces a positive backoff delay'

$permissionError = New-FakeErrorRecord -StatusCode 403 -Message 'Resource access denied.' -Headers @{
    'X-RateLimit-Remaining' = '100'
}
$permissionInfo = Get-CheckverFailureInfo -ErrorRecord $permissionError
Assert-Test ($permissionInfo.Classification -eq 'Forbidden') '403 without rate-limit evidence is classified as Forbidden'

$notFoundError = New-FakeErrorRecord -StatusCode 404 -Message 'Release asset was not found.'
$notFoundInfo = Get-CheckverFailureInfo -ErrorRecord $notFoundError
Assert-Test ($notFoundInfo.Classification -eq 'NotFound') '404 is classified separately as NotFound'

$retryResponse = [pscustomobject]@{
    StatusCode = 429
    Headers = @{ 'Retry-After' = '7' }
    Content = $null
}
Assert-Test ((Get-CheckverRateLimitDelaySeconds -Response $retryResponse) -eq 7) 'Retry-After is respected before reset-header fallback'

$multilineError = New-FakeErrorRecord -StatusCode 0 -Message ("First exception line" + $nl + "Second exception line")
$multilineInfo = Get-CheckverFailureInfo -ErrorRecord $multilineError
Assert-Test ($multilineInfo.Details.Contains("Second exception line")) 'Multi-line exception text remains multi-line in diagnostics'
Assert-Test ($multilineInfo.Details.Contains("Test stack line two")) 'Multi-line PowerShell stack trace remains intact'

$tempBucket = Join-Path $env:TEMP ("checkver-batch-tests-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tempBucket -Force | Out-Null
try {
    foreach ($name in @('broken-manifest', 'healthy-manifest')) {
        $manifest = [pscustomobject]@{
            version = '1.0'
            checkver = [pscustomobject]@{ url = 'https://example.invalid/releases' }
        }
        $manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $tempBucket "$name.json") -Encoding utf8
    }

    $mockInvoker = {
        param($ManifestName, $ManifestDirectory, $CheckverScript)
        if ($ManifestName -eq 'broken-manifest') {
            throw [System.Exception]::new("First manifest failed")
        }
        return "Mock Checkver passed for $ManifestName"
    }

    $batch = Invoke-CheckverBatch -Names @('broken-manifest', 'healthy-manifest') -BucketPath $tempBucket -CheckverPath 'mock-checkver.ps1' -CheckverInvoker $mockInvoker -NoSleep

    Assert-Test (@($batch.Failures).Count -eq 1) 'The failed manifest is recorded'
    Assert-Test (@($batch.Passed) -contains 'healthy-manifest') 'The next manifest is checked after the previous manifest fails'

    $finalGateFailed = $false
    try {
        Assert-CheckverBatchSucceeded -Result $batch
    } catch {
        $finalGateFailed = $true
    }
    Assert-Test $finalGateFailed 'A batch with any failures returns a terminating final error'
} finally {
    Remove-Item -LiteralPath $tempBucket -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "All $script:assertionCount Checkver diagnostics tests passed."
