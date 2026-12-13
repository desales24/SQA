<#
.SYNOPSIS
    Helper runner Newman CLI untuk modul 04 Auth & Quota (Fransiskus Desales Bayu Priatmoko).
.DESCRIPTION
    Menjalankan skenario Newman CLI (functional, mock, burst, cooldown), mengekspor Newman HTML report
    dan burst_rate_limit.json ke folder output\, serta menyensor otomatis API key riil di file hasil.
#>
param(
    [ValidateSet("functional", "mock", "burst", "cooldown")]
    [string]$Mode,
    [string]$ApiKey,
    [string]$MockUrl,
    [int]$Iterations = 30
)

$ErrorActionPreference = "Stop"

# Pastikan PATH Node.js & npm global terbaca meskipun terminal belum di-restart
$extraPaths = @(
    "C:\Program Files\nodejs",
    (Join-Path $env:APPDATA "npm")
)
foreach ($ep in $extraPaths) {
    if ((Test-Path $ep) -and ($env:Path -notlike "*$ep*")) {
        $env:Path = "$ep;$env:Path"
    }
}

$newmanCmd = Get-Command newman.cmd -ErrorAction SilentlyContinue
if (-not $newmanCmd) {
    Write-Error "Newman CLI (newman.cmd) belum ditemukan. Pastikan Node.js & Newman sudah terpasang (npm.cmd install -g newman newman-reporter-htmlextra), lalu buka ulang terminal."
    exit 1
}

$collectionPath = Join-Path $PSScriptRoot "..\postmant\REST_Countries_v5_Auth_Quota.postman_collection.json"
$envPath        = Join-Path $PSScriptRoot "..\postmant\REST_Countries_v5_Auth_Quota.postman_environment.json"
$outputDir      = Join-Path $PSScriptRoot "output"

if (-not (Test-Path $collectionPath)) {
    Write-Error "File Collection tidak ditemukan di: $collectionPath"
    exit 1
}
if (-not (Test-Path $envPath)) {
    Write-Error "File Environment tidak ditemukan di: $envPath"
    exit 1
}
if (-not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Path $outputDir | Out-Null
}

if (-not $Mode) {
    Write-Host ""
    Write-Host "=== Newman CLI Runner - Modul 04 Auth & Quota ===" -ForegroundColor Cyan
    Write-Host "1. functional -> TC-QTA-01 & TC-QTA-02 (delay 600 ms + HTML report)"
    Write-Host "2. mock       -> TC-QTA-05 Mock Quota 403 & Quota Guardian (+ HTML report)"
    Write-Host "3. burst      -> TC-QTA-03 Burst Rate Limit terisolasi (delay 0 ms + burst_rate_limit.json)"
    Write-Host "4. cooldown   -> TC-QTA-04 Cool-down Recovery (tunggu 11.5 detik + HTML report)"
    $choice = Read-Host "Pilih mode (1/2/3/4)"
    switch ($choice) {
        "1" { $Mode = "functional" }
        "2" { $Mode = "mock" }
        "3" { $Mode = "burst" }
        "4" { $Mode = "cooldown" }
        default {
            Write-Error "Pilihan tidak valid."
            exit 1
        }
    }
}

function Read-PlainApiKey {
    param([string]$ProvidedKey)
    if ($ProvidedKey) { return $ProvidedKey.Trim().Trim('"').Trim("'") }
    $sec = Read-Host "Masukkan API Key Free tier (input tidak ditampilkan saat diketik/paste)" -AsSecureString
    $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    try {
        return [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr).Trim().Trim('"').Trim("'")
    } finally {
        [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

function Protect-OutputFile {
    param(
        [string]$FilePath,
        [string]$SecretKey
    )
    if (-not $SecretKey -or -not (Test-Path $FilePath)) { return }
    $content = Get-Content -Raw -Path $FilePath -Encoding UTF8
    $escaped = [System.Uri]::EscapeDataString($SecretKey)
    $sanitized = $content.Replace($SecretKey, "<REDACTED_API_KEY>").Replace($escaped, "<REDACTED_API_KEY>")
    Set-Content -Path $FilePath -Value $sanitized -Encoding UTF8
}

function Export-BurstSummary {
    param(
        [string]$RawJsonPath,
        [string]$SummaryJsonPath
    )
    if (-not (Test-Path $RawJsonPath)) { return }
    try {
        $j = Get-Content -Raw -Path $RawJsonPath -Encoding UTF8 | ConvertFrom-Json
        $execs = $j.run.executions
        $rows = @()
        $idx = 0
        foreach ($e in $execs) {
            $idx++
            $cf = $e.response.header | Where-Object { $_.key -ieq 'CF-RAY' } | Select-Object -First 1
            $ra = $e.response.header | Where-Object { $_.key -ieq 'Retry-After' } | Select-Object -First 1
            $passed = @($e.assertions | Where-Object { -not $_.error }).Count
            $failed = @($e.assertions | Where-Object { $_.error }).Count
            $rows += [PSCustomObject]@{
                iteration        = $idx
                method           = $e.request.method
                code             = $e.response.code
                status           = $e.response.status
                responseTimeMs   = $e.response.responseTime
                cfRay            = $(if ($cf) { $cf.value } else { $null })
                retryAfter       = $(if ($ra) { $ra.value } else { $null })
                passedAssertions = $passed
                failedAssertions = $failed
            }
        }
        $summaryObj = [PSCustomObject]@{
            testCase          = "TC-QTA-03 Burst Rate Limit"
            startedAt         = ([DateTimeOffset]::FromUnixTimeMilliseconds($j.run.timings.started)).ToLocalTime().ToString("yyyy-MM-dd HH:mm:ss.fff zzz")
            completedAt       = ([DateTimeOffset]::FromUnixTimeMilliseconds($j.run.timings.completed)).ToLocalTime().ToString("yyyy-MM-dd HH:mm:ss.fff zzz")
            totalDurationMs   = ($j.run.timings.completed - $j.run.timings.started)
            avgResponseTimeMs = [Math]::Round($j.run.timings.responseAverage, 2)
            totalRequests     = $execs.Count
            statusCounts      = [PSCustomObject]@{
                http200 = @($rows | Where-Object { $_.code -eq 200 }).Count
                http429 = @($rows | Where-Object { $_.code -eq 429 }).Count
                http5xx = @($rows | Where-Object { $_.code -ge 500 }).Count
            }
            requests          = $rows
        }
        $summaryObj | ConvertTo-Json -Depth 5 | Set-Content -Path $SummaryJsonPath -Encoding UTF8
    } catch {
        Write-Warning "Gagal membuat ringkasan burst JSON: $_"
    }
}

# Cek apakah reporter htmlextra tersedia (fallback ke json/cli bila tidak ada)
$hasHtmlExtra = $false
try {
    $npmRoot = (& npm.cmd root -g 2>$null)
    if ($npmRoot -and (Test-Path (Join-Path $npmRoot "newman-reporter-htmlextra"))) {
        $hasHtmlExtra = $true
    }
} catch { }

$plainKey = ""
if ($Mode -in @("functional", "burst", "cooldown")) {
    $plainKey = Read-PlainApiKey -ProvidedKey $ApiKey
    if (-not $plainKey) {
        Write-Error "API Key wajib diisi untuk mode '$Mode'."
        exit 1
    }
}

$commonArgs = @(
    "run", $collectionPath,
    "-e", $envPath
)

$reportFilesToSanitize = @()

switch ($Mode) {
    "functional" {
        $htmlFile = Join-Path $outputDir "newman_functional_auth_report.html"
        $argsList = $commonArgs + @(
            "--folder", "01 - Functional Auth (TC-QTA-01 & TC-QTA-02)",
            "--env-var", "api_key=$plainKey",
            "--delay-request", "600"
        )
        if ($hasHtmlExtra) {
            $argsList += @("-r", "cli,htmlextra", "--reporter-htmlextra-export", $htmlFile)
            $reportFilesToSanitize += $htmlFile
        } else {
            Write-Warning "newman-reporter-htmlextra belum terpasang; menjalankan reporter CLI saja."
            $argsList += @("-r", "cli")
        }
    }
    "mock" {
        if (-not $MockUrl) {
            $MockUrl = (Read-Host "Masukkan URL Postman Mock Server (tanpa / di akhir)").Trim()
        }
        $MockUrl = $MockUrl.TrimEnd("/")
        if (-not $MockUrl) {
            Write-Error "MockUrl wajib diisi untuk mode 'mock'."
            exit 1
        }
        $htmlFile = Join-Path $outputDir "newman_mock_quota_403_report.html"
        $argsList = $commonArgs + @(
            "--folder", "04 - Mock Quota 403 & Quota Guardian (TC-QTA-05)",
            "--env-var", "mock_base_url=$MockUrl",
            "--delay-request", "600"
        )
        if ($hasHtmlExtra) {
            $argsList += @("-r", "cli,htmlextra", "--reporter-htmlextra-export", $htmlFile)
        } else {
            $argsList += @("-r", "cli")
        }
    }
    "burst" {
        if ($Iterations -lt 25 -or $Iterations -gt 30) {
            Write-Warning "Jumlah iterasi ($Iterations) berada di luar rentang standar laporan (25-30)."
        }
        $jsonFile = Join-Path $outputDir "burst_rate_limit.json"
        $htmlFile = Join-Path $outputDir "newman_burst_report.html"
        $argsList = $commonArgs + @(
            "--folder", "02 - Burst Rate Limit (TC-QTA-03 - Isolated 25-30x, 0ms)",
            "--env-var", "api_key=$plainKey",
            "-n", "$Iterations"
        )
        if ($hasHtmlExtra) {
            $argsList += @("-r", "cli,json,htmlextra", "--reporter-json-export", $jsonFile, "--reporter-htmlextra-export", $htmlFile)
            $reportFilesToSanitize += @($jsonFile, $htmlFile)
        } else {
            $argsList += @("-r", "cli,json", "--reporter-json-export", $jsonFile)
            $reportFilesToSanitize += $jsonFile
        }
    }
    "cooldown" {
        $htmlFile = Join-Path $outputDir "newman_cooldown_recovery_report.html"
        $argsList = $commonArgs + @(
            "--folder", "03 - Cool-down Recovery (TC-QTA-04 - Wait 11-12s)",
            "--env-var", "api_key=$plainKey",
            "--env-var", "auto_cooldown_wait=true",
            "--env-var", "cooldown_wait_ms=11500"
        )
        if ($hasHtmlExtra) {
            $argsList += @("-r", "cli,htmlextra", "--reporter-htmlextra-export", $htmlFile)
            $reportFilesToSanitize += $htmlFile
        } else {
            $argsList += @("-r", "cli")
        }
    }
}

Write-Host ""
Write-Host "Menjalankan Newman mode '$Mode'..." -ForegroundColor Green

$exitCode = 1
$prevPref = $ErrorActionPreference
try {
    $ErrorActionPreference = "Continue"
    & newman.cmd @argsList
    $exitCode = $LASTEXITCODE
} finally {
    $ErrorActionPreference = $prevPref
    foreach ($rf in $reportFilesToSanitize) {
        Protect-OutputFile -FilePath $rf -SecretKey $plainKey
    }
    if ($Mode -eq "burst") {
        $summaryPath = Join-Path $outputDir "burst_rate_limit_summary.json"
        Export-BurstSummary -RawJsonPath (Join-Path $outputDir "burst_rate_limit.json") -SummaryJsonPath $summaryPath
        if (Test-Path $summaryPath) {
            $reportFilesToSanitize += $summaryPath
        }
    }
}

if ($reportFilesToSanitize.Count -gt 0) {
    Write-Host ""
    Write-Host "File hasil tersimpan (dan API key sudah disensor otomatis):" -ForegroundColor Cyan
    foreach ($rf in $reportFilesToSanitize) {
        if (Test-Path $rf) { Write-Host " - $rf" }
    }
}

exit $exitCode
