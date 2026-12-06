function Get-CheckverObjectProperty {
    param(
        [AllowNull()][object]$InputObject,
        [Parameter(Mandatory)][string]$Name
    )

    if ($null -eq $InputObject) { return $null }
    $property = $InputObject.PSObject.Properties[$Name]
    if ($null -ne $property) { return $property.Value }
    return $null
}

function Get-CheckverResponseHeader {
    param(
        [AllowNull()][object]$Response,
        [Parameter(Mandatory)][string]$Name
    )

    if ($null -eq $Response) { return $null }

    $headerSets = @(
        (Get-CheckverObjectProperty -InputObject $Response -Name 'Headers'),
        (Get-CheckverObjectProperty -InputObject (Get-CheckverObjectProperty -InputObject $Response -Name 'Content') -Name 'Headers')
    )

    foreach ($headers in $headerSets) {
        if ($null -eq $headers) { continue }

        if ($headers -is [System.Collections.IDictionary]) {
            foreach ($key in $headers.Keys) {
                if ([string]$key -ieq $Name) {
                    return (@($headers[$key]) -join ', ')
                }
            }
        }

        try {
            if ($headers.PSObject.Methods['GetValues']) {
                $values = @($headers.GetValues($Name))
                if ($values.Count -gt 0) { return ($values -join ', ') }
            }
        } catch { }

        foreach ($header in $headers) {
            if ($null -ne $header.Name -and [string]$header.Name -ieq $Name) {
                return (@($header.Value) -join ', ')
            }
        }
    }

    return $null
}

function Get-CheckverResponseBody {
    param([AllowNull()][object]$Response)

    $content = Get-CheckverObjectProperty -InputObject $Response -Name 'Content'
    if ($null -eq $content) { return $null }
    if ($content -is [string]) { return $content }

    try {
        if ($content.PSObject.Methods['ReadAsStringAsync']) {
            return $content.ReadAsStringAsync().GetAwaiter().GetResult()
        }
    } catch { }

    $rawContent = Get-CheckverObjectProperty -InputObject $content -Name 'RawContent'
    if ($null -ne $rawContent) { return [string]$rawContent }
    return $null
}

function Get-CheckverHttpResponse {
    param([AllowNull()][object]$ErrorRecord)

    $exception = Get-CheckverObjectProperty -InputObject $ErrorRecord -Name 'Exception'
    $depth = 0
    while ($null -ne $exception -and $depth -lt 12) {
        $response = Get-CheckverObjectProperty -InputObject $exception -Name 'Response'
        if ($null -ne $response) { return $response }
        $exception = Get-CheckverObjectProperty -InputObject $exception -Name 'InnerException'
        $depth++
    }

    return $null
}

function Get-CheckverRateLimitDelaySeconds {
    param([AllowNull()][object]$Response)

    $retryAfter = Get-CheckverResponseHeader -Response $Response -Name 'Retry-After'
    if (-not [string]::IsNullOrWhiteSpace([string]$retryAfter)) {
        $retrySeconds = 0
        if ([int]::TryParse(([string]$retryAfter).Trim(), [ref]$retrySeconds)) {
            return [Math]::Max(1, $retrySeconds)
        }

        $retryDate = [DateTimeOffset]::MinValue
        if ([DateTimeOffset]::TryParse([string]$retryAfter, [ref]$retryDate)) {
            return [Math]::Max(1, [int][Math]::Ceiling(($retryDate - [DateTimeOffset]::UtcNow).TotalSeconds))
        }
    }

    $remaining = Get-CheckverResponseHeader -Response $Response -Name 'X-RateLimit-Remaining'
    $reset = Get-CheckverResponseHeader -Response $Response -Name 'X-RateLimit-Reset'
    $resetEpoch = 0L
    if ([string]$remaining -eq '0' -and [long]::TryParse([string]$reset, [ref]$resetEpoch)) {
        $resetTime = [DateTimeOffset]::FromUnixTimeSeconds($resetEpoch)
        return [Math]::Max(1, [int][Math]::Ceiling(($resetTime - [DateTimeOffset]::UtcNow).TotalSeconds) + 1)
    }

    # GitHub's documented fallback for a secondary rate limit without Retry-After.
    return 60
}

function Get-CheckverFailureInfo {
    param(
        [Parameter(Mandatory)][object]$ErrorRecord,
        [AllowNull()][object[]]$Output = @()
    )

    $exception = Get-CheckverObjectProperty -InputObject $ErrorRecord -Name 'Exception'
    $response = Get-CheckverHttpResponse -ErrorRecord $ErrorRecord
    $statusCode = $null

    if ($null -ne $response) {
        $statusValue = Get-CheckverObjectProperty -InputObject $response -Name 'StatusCode'
        if ($null -ne $statusValue) {
            try { $statusCode = [int]$statusValue } catch { }
        }
    }

    $errorDetails = Get-CheckverObjectProperty -InputObject $ErrorRecord -Name 'ErrorDetails'
    $errorDetailsMessage = Get-CheckverObjectProperty -InputObject $errorDetails -Name 'Message'
    $exceptionText = $null
    if ($null -ne $exception) {
        try { $exceptionText = $exception.ToString() } catch { $exceptionText = [string]$exception }
    }

    $recordText = $null
    try { $recordText = $ErrorRecord.ToString() } catch { $recordText = [string]$ErrorRecord }
    $outputText = (@($Output | ForEach-Object { [string]$_ }) -join [Environment]::NewLine)
    $responseBody = Get-CheckverResponseBody -Response $response

    $combinedLines = @(
        $recordText,
        $errorDetailsMessage,
        $exceptionText,
        $responseBody,
        $outputText
    ) | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) }
    $combinedText = $combinedLines -join [Environment]::NewLine

    if ($null -eq $statusCode -and $combinedText -match '(?i)\b(?:HTTP(?:/\d(?:\.\d)?)?\s*)?(401|403|404|429)\b') {
        $statusCode = [int]$Matches[1]
    }

    $remaining = Get-CheckverResponseHeader -Response $response -Name 'X-RateLimit-Remaining'
    $retryAfter = Get-CheckverResponseHeader -Response $response -Name 'Retry-After'
    $rateLimitPattern = '(?i)API rate limit exceeded|secondary rate.?limit|rate limit exceeded|too many requests'
    $isRateLimit = (
        $statusCode -eq 429 -or
        $combinedText -match $rateLimitPattern -or
        [string]$remaining -eq '0' -or
        ($statusCode -eq 403 -and -not [string]::IsNullOrWhiteSpace([string]$retryAfter))
    )

    $classification = 'CheckverError'
    $hint = 'Review the Checkver error, manifest, and source URL.'
    if ($isRateLimit) {
        $classification = 'RateLimit'
        $hint = 'A rate limit was detected. Wait according to Retry-After or X-RateLimit-Reset before retrying requests.'
    } elseif ($statusCode -eq 403) {
        $classification = 'Forbidden'
        $hint = 'HTTP 403 is not necessarily a rate limit; check permissions, blocking, and source access settings.'
    } elseif ($statusCode -eq 404) {
        $classification = 'NotFound'
        $hint = 'HTTP 404: check the release URL and asset filename. GitHub may also hide a private resource when access is missing.'
    } elseif ($statusCode -eq 401) {
        $classification = 'Unauthorized'
        $hint = 'HTTP 401: check authentication, token, and required permissions.'
    } elseif ($null -ne $statusCode -and $statusCode -ge 400) {
        $classification = 'HttpError'
        $hint = "HTTP $statusCode response; inspect the source response and manifest settings."
    }

    $safeHeaders = [ordered]@{}
    foreach ($headerName in @('Retry-After', 'X-RateLimit-Remaining', 'X-RateLimit-Reset', 'X-GitHub-Request-Id')) {
        $headerValue = Get-CheckverResponseHeader -Response $response -Name $headerName
        if (-not [string]::IsNullOrWhiteSpace([string]$headerValue)) {
            $safeHeaders[$headerName] = [string]$headerValue
        }
    }

    $details = [System.Collections.Generic.List[string]]::new()
    $details.Add("Classification: $classification")
    if ($null -ne $statusCode) { $details.Add("HTTP status: $statusCode") }
    $details.Add("Suggested action: $hint")
    if ($safeHeaders.Count -gt 0) {
        $details.Add("Rate-limit/request headers: " + (($safeHeaders.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '; '))
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$recordText)) {
        $details.Add('')
        $details.Add('ErrorRecord:')
        $details.Add([string]$recordText)
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$errorDetailsMessage)) {
        $details.Add('')
        $details.Add('ErrorDetails:')
        $details.Add([string]$errorDetailsMessage)
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$exceptionText)) {
        $details.Add('')
        $details.Add('Exception.ToString():')
        $details.Add([string]$exceptionText)
    }
    $scriptStack = Get-CheckverObjectProperty -InputObject $ErrorRecord -Name 'ScriptStackTrace'
    if (-not [string]::IsNullOrWhiteSpace([string]$scriptStack)) {
        $details.Add('')
        $details.Add('ScriptStackTrace:')
        $details.Add([string]$scriptStack)
    }
    $invocation = Get-CheckverObjectProperty -InputObject $ErrorRecord -Name 'InvocationInfo'
    $positionMessage = Get-CheckverObjectProperty -InputObject $invocation -Name 'PositionMessage'
    if (-not [string]::IsNullOrWhiteSpace([string]$positionMessage)) {
        $details.Add('')
        $details.Add('Invocation position:')
        $details.Add([string]$positionMessage)
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$responseBody)) {
        $details.Add('')
        $details.Add('HTTP response body:')
        $details.Add([string]$responseBody)
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$outputText)) {
        $details.Add('')
        $details.Add('Captured Checkver output:')
        $details.Add([string]$outputText)
    }

    $delaySeconds = 0
    if ($isRateLimit) { $delaySeconds = Get-CheckverRateLimitDelaySeconds -Response $response }

    return [pscustomobject]@{
        Name                     = $null
        Classification           = $classification
        HttpStatus               = $statusCode
        IsRateLimit              = [bool]$isRateLimit
        RateLimitDelaySeconds    = [int]$delaySeconds
        Message                  = [string]$recordText
        SuggestedAction          = $hint
        ResponseHeaders          = $safeHeaders
        ResponseBody             = [string]$responseBody
        Output                   = [string]$outputText
        Details                  = ($details -join [Environment]::NewLine)
    }
}

function Invoke-CheckverBatch {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string[]]$Names,
        [Parameter(Mandatory)][string]$BucketPath,
        [Parameter(Mandatory)][string]$CheckverPath,
        [scriptblock]$CheckverInvoker = {
            param($ManifestName, $ManifestDirectory, $CheckverScript)
            & $CheckverScript -App $ManifestName -Dir $ManifestDirectory -Update -ThrowError *>&1
        },
        [ValidateRange(0, 3600)][int]$SuccessDelaySeconds = 1,
        [switch]$NoSleep
    )

    $passed = [System.Collections.Generic.List[string]]::new()
    $skipped = [System.Collections.Generic.List[string]]::new()
    $failures = [System.Collections.Generic.List[object]]::new()

    foreach ($name in $Names) {
        $manifestPath = Join-Path $BucketPath "$name.json"
        $output = @()

        try {
            if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
                throw "Manifest file missing: $manifestPath"
            }

            $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding utf8 | ConvertFrom-Json -ErrorAction Stop
            if (-not $manifest.checkver) {
                $skipped.Add($name)
                Write-Host "SKIP $name :: no checkver"
                continue
            }

            Write-Host "========== Checkver: $name =========="
            $output = @(& $CheckverInvoker $name $BucketPath $CheckverPath)
            foreach ($line in $output) { Write-Host ([string]$line) }
            $passed.Add($name)
            Write-Host "PASS $name"

            $outputText = (@($output | ForEach-Object { [string]$_ }) -join [Environment]::NewLine)
            if ($outputText -match '(?i)API rate limit exceeded|secondary rate.?limit|rate limit exceeded|too many requests|\b429\b') {
                $delay = 60
                Write-Warning "Rate-limit text found in successful output; waiting $delay seconds before the next manifest."
            } else {
                $delay = $SuccessDelaySeconds
            }
        } catch {
            $failure = Get-CheckverFailureInfo -ErrorRecord $_ -Output $output
            $failure.Name = $name
            $failures.Add($failure)

            Write-Host "FAIL $name :: $($failure.Classification) :: HTTP $($failure.HttpStatus)"
            Write-Host $failure.Details

            $delay = 0
            if ($failure.IsRateLimit) {
                $delay = [int]$failure.RateLimitDelaySeconds
                Write-Warning "GitHub rate limit detected; waiting $delay seconds before continuing."
            }
        }

        if (-not $NoSleep -and $delay -gt 0) {
            Start-Sleep -Seconds $delay
        }
    }

    return [pscustomobject]@{
        Total    = $Names.Count
        Passed   = @($passed.ToArray())
        Skipped  = @($skipped.ToArray())
        Failures = @($failures.ToArray())
    }
}

function Assert-CheckverBatchSucceeded {
    param([Parameter(Mandatory)][object]$Result)

    $failureCount = @($Result.Failures).Count
    if ($failureCount -gt 0) {
        $failedNames = @($Result.Failures | ForEach-Object {
            if ($_.HttpStatus) { "$($_.Name) [$($_.Classification), HTTP $($_.HttpStatus)]" }
            else { "$($_.Name) [$($_.Classification)]" }
        })
        throw "Checkver validation failed for $failureCount manifest(s): $($failedNames -join ', '). Full diagnostics were written to the workflow artifact."
    }
}
