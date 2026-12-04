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

    Assert-Test "patch_tulip_dynamic_rom.ps1 pure .NET patcher fixes mock ROM ZIP cleanly" {
        if (-not $script:SessionTempDir) {
            $script:SessionTempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("NexCore_TulipTests_{0}_{1}" -f $PID, ([Guid]::NewGuid().ToString("N").Substring(0, 8)))
            New-Item -ItemType Directory -Path $script:SessionTempDir -Force | Out-Null
        }
        Add-Type -AssemblyName System.IO.Compression
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $inZip = Join-Path $script:SessionTempDir "mock_bouquet_rom.zip"
        $outZip = Join-Path $script:SessionTempDir "mock_bouquet_rom_fixed.zip"
        if (Test-Path -LiteralPath $inZip) { Remove-Item -LiteralPath $inZip -Force }
        if (Test-Path -LiteralPath $outZip) { Remove-Item -LiteralPath $outZip -Force }

        $raw = New-Object byte[] 512
        [Array]::Copy([BitConverter]::GetBytes([uint32]0x414C5030), 0, $raw, 0, 4)
        [Array]::Copy([BitConverter]::GetBytes([uint16]1), 0, $raw, 4, 2)
        [Array]::Copy([BitConverter]::GetBytes([uint32]80), 0, $raw, 8, 4)
        [Array]::Copy([BitConverter]::GetBytes([uint32]128), 0, $raw, 44, 4)
        [Array]::Copy([BitConverter]::GetBytes([uint64]872415232), 0, $raw, 92, 8)
        [Array]::Copy([System.Text.Encoding]::ASCII.GetBytes("cust"), 0, $raw, 100, 4)

        $z = [System.IO.Compression.ZipFile]::Open($inZip, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            $e = $z.CreateEntry("unsparse_super_empty.img", [System.IO.Compression.CompressionLevel]::NoCompression)
            $s = $e.Open(); $s.Write($raw, 0, $raw.Length); $s.Dispose()
            $e2 = $z.CreateEntry("boot.img", [System.IO.Compression.CompressionLevel]::NoCompression)
            $b2 = [System.Text.Encoding]::ASCII.GetBytes("BOOT_DATA")
            $s2 = $e2.Open(); $s2.Write($b2, 0, $b2.Length); $s2.Dispose()
        } finally { $z.Dispose() }

        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        try {
            & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $patcherScript -RomZip $inZip -OutZip $outZip -PreferPurePowerShell 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $outZip)) { return $false }
        } finally { $ErrorActionPreference = $prev }

        $zr = [System.IO.Compression.ZipFile]::OpenRead($outZip)
        try {
            $metaEntries = @($zr.Entries | Where-Object { $_.FullName -eq "unsparse_super_empty.img" })
            if ($metaEntries.Count -ne 1) { return $false }
            $ms = New-Object System.IO.MemoryStream
            $es = $metaEntries[0].Open(); $es.CopyTo($ms); $es.Dispose()
            $outBytes = $ms.ToArray(); $ms.Dispose()
            $patchedSize = [BitConverter]::ToUInt64($outBytes, 92)
            $sha = [System.Security.Cryptography.SHA256]::Create()
            $tblHash = $sha.ComputeHash($outBytes, 80, 128)
            $hdrCopy = New-Object byte[] 80
            [Array]::Copy($outBytes, 0, $hdrCopy, 0, 80)
            [Array]::Clear($hdrCopy, 12, 32)
            $hdrHash = $sha.ComputeHash($hdrCopy, 0, 80)
            $sha.Dispose()
            $tblOk = ([BitConverter]::ToString($tblHash) -eq [BitConverter]::ToString($outBytes[48..79]))
            $hdrOk = ([BitConverter]::ToString($hdrHash) -eq [BitConverter]::ToString($outBytes[12..43]))
            return ($patchedSize -eq 871366656 -and $tblOk -and $hdrOk)
        } finally { $zr.Dispose() }
    }

    # 3. Fail-Closed Gates & Batch Script Hygiene
    $optimizeScript = Join-Path $repoRoot "scripts\optimize_android17.ps1"
    $restoreScript = Join-Path $repoRoot "scripts\restore_android17.ps1"
    $driverCmd = Join-Path $repoRoot "drivers\install_drivers.cmd"

    Assert-Test "drivers\install_drivers.cmd uses fltmc (not net session) and CRLF" {
        $bytes = [System.IO.File]::ReadAllBytes($driverCmd)
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        $txt = [System.Text.Encoding]::UTF8.GetString($bytes)
        return (-not $hasBom -and ($txt -match "fltmc") -and ($txt -notmatch "net session") -and ($txt -match "`r`n"))
    }

    Assert-Test "optimize_android17.ps1 aborts safely when disconnected" {
        $prevSerial = $env:ANDROID_SERIAL
        $env:ANDROID_SERIAL = "NONEXISTENT_TEST_SERIAL_000"
        try {
            $p = Start-Process powershell -ArgumentList "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$optimizeScript`"" -PassThru -WindowStyle Hidden
            if (-not $p.WaitForExit(5000)) { try { $p.Kill() } catch {}; return $false }
            return ($p.ExitCode -ne 0)
        } finally {
            if ($null -eq $prevSerial) { Remove-Item Env:ANDROID_SERIAL -ErrorAction SilentlyContinue } else { $env:ANDROID_SERIAL = $prevSerial }
        }
    }

    Assert-Test "restore_android17.ps1 aborts safely when disconnected" {
        $prevSerial = $env:ANDROID_SERIAL
        $env:ANDROID_SERIAL = "NONEXISTENT_TEST_SERIAL_000"
        try {
            $p = Start-Process powershell -ArgumentList "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$restoreScript`"" -PassThru -WindowStyle Hidden
            if (-not $p.WaitForExit(5000)) { try { $p.Kill() } catch {}; return $false }
            return ($p.ExitCode -ne 0)
        } finally {
            if ($null -eq $prevSerial) { Remove-Item Env:ANDROID_SERIAL -ErrorAction SilentlyContinue } else { $env:ANDROID_SERIAL = $prevSerial }
        }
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
