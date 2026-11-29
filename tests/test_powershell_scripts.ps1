#Requires -Version 5.1
<#
.SYNOPSIS
    Automated Test Suite for Tulip PowerShell Scripts (NexCore Standard).
#>
[CmdletBinding()]
param(
    [switch]$DebugMode
)

$ErrorActionPreference = "Stop"
$script:Sw = [System.Diagnostics.Stopwatch]::StartNew()
$script:EnableDebug = $DebugMode -or ($env:NEXCORE_DEBUG -eq "1")
$script:SessionTempDir = $null

function Write-NexCoreLog {
    param(
        [Parameter(Mandatory = $true)][ValidateSet("INFO", "SUCCESS", "WARN", "ERROR", "DEBUG")][string]$Level,
        [Parameter(Mandatory = $true)][string]$Message
    )
    if ($Level -eq "DEBUG" -and -not $script:EnableDebug) { return }
    $color = switch ($Level) {
        "SUCCESS" { "Green" }
        "WARN"    { "Yellow" }
        "ERROR"   { "Red" }
        "DEBUG"   { "DarkGray" }
        default   { "Gray" }
    }
    Write-Host ("[{0,-7}] {1}" -f $Level, $Message) -ForegroundColor $color
}

function Clear-NexCoreSessionTemp {
    if ([string]::IsNullOrWhiteSpace($script:SessionTempDir)) { return }
    $tempRoot = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())
    $candidate = [System.IO.Path]::GetFullPath($script:SessionTempDir)
    if (-not $candidate.StartsWith($tempRoot, [System.StringComparison]::OrdinalIgnoreCase)) { return }
    if ((Split-Path -Leaf $candidate) -notlike "NexCore_TulipTests_*") { return }
    if (Test-Path -LiteralPath $candidate) {
        try {
            Remove-Item -LiteralPath $candidate -Recurse -Force -ErrorAction Stop
        } catch {
            Write-NexCoreLog -Level "WARN" -Message "Could not cleanup '$candidate': $($_.Exception.Message)"
        }
    }
}

$repoRoot = Split-Path $PSScriptRoot -Parent
$failedTests = 0
$totalTests = 0

function Assert-Test {
    param([string]$Name, [scriptblock]$Condition)
    $script:totalTests++
    try {
        $result = & $Condition
        if ($result) {
            Write-NexCoreLog -Level "SUCCESS" -Message $Name
        } else {
            Write-NexCoreLog -Level "ERROR" -Message "$Name (Assertion returned false)"
            $script:failedTests++
        }
    } catch {
        Write-NexCoreLog -Level "ERROR" -Message "$Name ($($_.Exception.Message))"
        $script:failedTests++
    }
}

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  NexCore | Tulip PowerShell Verification Suite v1.2" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan

try {
    # 1. AST & UTF-8 BOM Validation
    $psFiles = @(Get-ChildItem -Path $repoRoot -Recurse -Filter "*.ps1" -File | Where-Object { $_.FullName -notmatch '\\\.git\\' })
    foreach ($f in $psFiles) {
        Assert-Test "PS 5.1 AST + UTF-8 BOM: $($f.Name)" {
            $tokens = $null; $errors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
            $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
            $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
            return ($errors.Count -eq 0 -and $hasBom)
        }
    }

    # 2. Patcher Script Tests
    $patcherScript = Join-Path $repoRoot "scripts\patch_tulip_dynamic_rom.ps1"
    Assert-Test "patch_tulip_dynamic_rom.ps1 rejects missing ZIP with non-zero exit" {
        $p = Start-Process powershell -ArgumentList "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$patcherScript`" -RomZip `"$repoRoot\nonexistent_test.zip`"" -PassThru -WindowStyle Hidden
        if (-not $p.WaitForExit(5000)) { try { $p.Kill() } catch {}; return $false }
        return ($p.ExitCode -ne 0)
    }

    Assert-Test "patch_tulip_dynamic_rom.ps1 supports -WhatIf cleanly" {
        $script:SessionTempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("NexCore_TulipTests_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8)))
        New-Item -ItemType Directory -Path $script:SessionTempDir -Force | Out-Null
        $dummyFile = Join-Path $script:SessionTempDir "dummy_rom.zip"
        [System.IO.File]::WriteAllText($dummyFile, "DUMMY_DATA", [System.Text.Encoding]::ASCII)
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            $output = & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $patcherScript -RomZip $dummyFile -WhatIf 2>&1
            return ($LASTEXITCODE -eq 0 -and (($output | Out-String) -match "What if:"))
        } finally {
            $ErrorActionPreference = $prev
        }
    }

    # 3. Fail-Closed Gates
    $optimizeScript = Join-Path $repoRoot "scripts\optimize_android17.ps1"
    $restoreScript = Join-Path $repoRoot "scripts\restore_android17.ps1"

    Assert-Test "optimize_android17.ps1 aborts safely when disconnected" {
        $p = Start-Process powershell -ArgumentList "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$optimizeScript`"" -PassThru -WindowStyle Hidden
        if (-not $p.WaitForExit(5000)) { try { $p.Kill() } catch {}; return $false }
        return ($p.ExitCode -ne 0)
    }

    Assert-Test "restore_android17.ps1 aborts safely when disconnected" {
        $p = Start-Process powershell -ArgumentList "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$restoreScript`"" -PassThru -WindowStyle Hidden
        if (-not $p.WaitForExit(5000)) { try { $p.Kill() } catch {}; return $false }
        return ($p.ExitCode -ne 0)
    }

    $script:Sw.Stop()
    $elapsedMs = [math]::Round($script:Sw.Elapsed.TotalMilliseconds, 1)
    if ($failedTests -eq 0) {
        Write-NexCoreLog -Level "SUCCESS" -Message "Summary: $totalTests run, 0 failed ($elapsedMs ms)."
        exit 0
    }
    Write-NexCoreLog -Level "ERROR" -Message "Summary: $totalTests run, $failedTests failed ($elapsedMs ms)."
    exit 1
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "Test suite error: $($_.Exception.Message)"
    exit 1
} finally {
    Clear-NexCoreSessionTemp
}
