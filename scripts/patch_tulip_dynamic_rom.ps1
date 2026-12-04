#Requires -Version 5.1
<#
.SYNOPSIS
    One-Click Dynamic Partitions ROM Patcher for Redmi Note 6 Pro (Tulip) (NexCore Standard).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Position = 0, Mandatory = $false)]
    [string]$RomZip,

    [Parameter(Position = 1, Mandatory = $false)]
    [string]$OutZip,

    [switch]$Force,
    [switch]$PreferPurePowerShell,
    [switch]$DebugMode
)

$ErrorActionPreference = "Stop"
$script:Sw = [System.Diagnostics.Stopwatch]::StartNew()
$script:EnableDebug = $DebugMode -or ($env:NEXCORE_DEBUG -eq "1")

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

function Invoke-PureDotNetLpPatchBuffer {
    param([byte[]]$Raw, [string]$EntryName)

    [uint64]$whyredCust = 872415232
    [uint64]$tulipCust  = 871366656
    [uint32]$lpMagic    = 0x414C5030

    $tulipBytes = [BitConverter]::GetBytes($tulipCust)
    $custBytes = [System.Text.Encoding]::ASCII.GetBytes("cust")
    $patched = 0

    for ($i = 0; $i -le ($Raw.Length - 8); $i++) {
        $val = [BitConverter]::ToUInt64($Raw, $i)
        if ($val -eq $whyredCust) {
            $winStart = [Math]::Max(0, $i - 32)
            $winLen   = [Math]::Min($Raw.Length, $i + 44) - $winStart
            $sliceStr = [System.Text.Encoding]::ASCII.GetString($Raw, $winStart, $winLen)
            if ($sliceStr.Contains("cust")) {
                [Array]::Copy($tulipBytes, 0, $Raw, $i, 8)
                $patched++
            }
        }
    }

    if ($patched -eq 0) {
        for ($i = 0; $i -le ($Raw.Length - 8); $i++) {
            if ([BitConverter]::ToUInt64($Raw, $i) -eq $whyredCust) {
                [Array]::Copy($tulipBytes, 0, $Raw, $i, 8)
                $patched++
            }
        }
    }

    if ($patched -gt 0) {
        Write-NexCoreLog -Level "INFO" -Message "[$EntryName] Replaced $patched instance(s) of Whyred cust size ($whyredCust -> $tulipCust)"
    } else {
        Write-NexCoreLog -Level "WARN" -Message "[$EntryName] No Whyred cust size ($whyredCust) found; may already be patched."
    }

    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hdrCount = 0
        for ($i = 0; $i -le ($Raw.Length - 80); $i++) {
            if ([BitConverter]::ToUInt32($Raw, $i) -eq $lpMagic) {
                $hdrSize = [BitConverter]::ToUInt32($Raw, $i + 8)
                $tblSize = [BitConverter]::ToUInt32($Raw, $i + 44)
                $tblOff  = $i + $hdrSize
                if ($hdrSize -lt 80 -or ($i + $hdrSize) -gt $Raw.Length -or ($tblOff + $tblSize) -gt $Raw.Length) {
                    continue
                }
                $tblHash = $sha.ComputeHash($Raw, [int]$tblOff, [int]$tblSize)
                [Array]::Copy($tblHash, 0, $Raw, $i + 48, 32)

                [Array]::Clear($Raw, $i + 12, 32)
                $hdrHash = $sha.ComputeHash($Raw, $i, [int]$hdrSize)
                [Array]::Copy($hdrHash, 0, $Raw, $i + 12, 32)
                $hdrCount++
            }
        }
        Write-NexCoreLog -Level "INFO" -Message "[$EntryName] Recalculated SHA-256 on $hdrCount LpMetadata header(s)"
    } finally {
        $sha.Dispose()
    }
    return $Raw
}

function Invoke-PureDotNetZipPatch {
    param([string]$InputZip, [string]$OutputZip, [switch]$AllowForce)

    if (-not $OutputZip) {
        $dir  = [System.IO.Path]::GetDirectoryName((Resolve-Path -LiteralPath $InputZip).Path)
        $base = [System.IO.Path]::GetFileNameWithoutExtension($InputZip)
        $ext  = [System.IO.Path]::GetExtension($InputZip)
        $OutputZip = Join-Path $dir "$base-tulip-fixed$ext"
    }

    $inFull  = [System.IO.Path]::GetFullPath($InputZip)
    $outFull = [System.IO.Path]::GetFullPath($OutputZip)
    if ($inFull.Equals($outFull, [System.StringComparison]::OrdinalIgnoreCase) -and -not $AllowForce) {
        throw "Output path cannot match input path without -Force."
    }

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $targetNames = @("unsparse_super_empty.img", "super_dummy.img")
    $workTmp = "$outFull.tmp"
    if (Test-Path -LiteralPath $workTmp) { Remove-Item -LiteralPath $workTmp -Force }

    $foundTargets = New-Object System.Collections.Generic.List[string]
    $inArchive = [System.IO.Compression.ZipFile]::OpenRead($inFull)
    try {
        foreach ($entry in $inArchive.Entries) {
            if ([string]::IsNullOrEmpty($entry.Name)) { continue }
            if ($targetNames -contains $entry.Name) {
                $foundTargets.Add($entry.FullName)
            }
        }
    } finally {
        $inArchive.Dispose()
    }

    if ($foundTargets.Count -eq 0) {
        throw "Neither unsparse_super_empty.img nor super_dummy.img found in archive."
    }

    $7zCandidates = @(
        (Get-Command "7z" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
        "C:\Program Files\7-Zip\7z.exe",
        "C:\Program Files (x86)\7-Zip\7z.exe"
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
    $sevenZip = $7zCandidates | Select-Object -First 1

    if ($sevenZip) {
        $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("TulipPatch_{0}" -f [Guid]::NewGuid().ToString("N").Substring(0, 8))
        New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
        try {
            $zRead = [System.IO.Compression.ZipFile]::OpenRead($inFull)
            try {
                foreach ($relName in $foundTargets) {
                    $e = $zRead.GetEntry($relName)
                    $ms = New-Object System.IO.MemoryStream
                    $s = $e.Open()
                    $s.CopyTo($ms)
                    $s.Dispose()
                    $buf = Invoke-PureDotNetLpPatchBuffer -Raw ($ms.ToArray()) -EntryName $relName
                    $ms.Dispose()
                    $dest = Join-Path $tempDir ($relName -replace '/', '\')
                    $destParent = Split-Path $dest -Parent
                    if (-not (Test-Path -LiteralPath $destParent)) { New-Item -ItemType Directory -Path $destParent -Force | Out-Null }
                    [System.IO.File]::WriteAllBytes($dest, $buf)
                }
            } finally {
                $zRead.Dispose()
            }
            Copy-Item -LiteralPath $inFull -Destination $workTmp -Force
            Push-Location -LiteralPath $tempDir
            try {
                & $sevenZip a -mx=0 $workTmp @($foundTargets) | Out-Null
                $szExit = $LASTEXITCODE
            } finally {
                Pop-Location
            }
            if ($szExit -ne 0) { throw "7-Zip exited with code $szExit" }
            Move-Item -LiteralPath $workTmp -Destination $outFull -Force
        } finally {
            if (Test-Path -LiteralPath $workTmp) { Remove-Item -LiteralPath $workTmp -Force -ErrorAction SilentlyContinue }
            if (Test-Path -LiteralPath $tempDir) { Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue }
        }
    } else {
        Write-NexCoreLog -Level "INFO" -Message "Using pure PowerShell/.NET ZIP writer (Python and 7-Zip not required)..."
        $zIn = [System.IO.Compression.ZipFile]::OpenRead($inFull)
        $zOut = [System.IO.Compression.ZipFile]::Open($workTmp, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($entry in $zIn.Entries) {
                if ([string]::IsNullOrEmpty($entry.Name)) { continue }
                if ($foundTargets -contains $entry.FullName) {
                    $ms = New-Object System.IO.MemoryStream
                    $srcStream = $entry.Open()
                    $srcStream.CopyTo($ms)
                    $srcStream.Dispose()
                    $patchedBuf = Invoke-PureDotNetLpPatchBuffer -Raw ($ms.ToArray()) -EntryName $entry.FullName
                    $ms.Dispose()
                    $newEntry = $zOut.CreateEntry($entry.FullName, [System.IO.Compression.CompressionLevel]::NoCompression)
                    $dstStream = $newEntry.Open()
                    $dstStream.Write($patchedBuf, 0, $patchedBuf.Length)
                    $dstStream.Dispose()
                } else {
                    $newEntry = $zOut.CreateEntry($entry.FullName, [System.IO.Compression.CompressionLevel]::Optimal)
                    $srcStream = $entry.Open()
                    $dstStream = $newEntry.Open()
                    $srcStream.CopyTo($dstStream)
                    $dstStream.Dispose()
                    $srcStream.Dispose()
                }
            }
        } finally {
            $zOut.Dispose()
            $zIn.Dispose()
        }
        Move-Item -LiteralPath $workTmp -Destination $outFull -Force
    }

    Write-NexCoreLog -Level "SUCCESS" -Message "Patched ROM generated -> $outFull"
}

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  NexCore | Tulip Dynamic Partitions ROM Patcher v1.2" -ForegroundColor Cyan
Write-Host "======================================================================" -ForegroundColor Cyan

try {
    if ([string]::IsNullOrWhiteSpace($RomZip)) {
        if ([Console]::IsInputRedirected -or $WhatIfPreference) {
            Write-NexCoreLog -Level "ERROR" -Message "RomZip parameter is required in non-interactive mode."
            exit 1
        }
        $RomZip = (Read-Host "Enter full path to the ROM ZIP file (or drag & drop here)").Trim('"').Trim("'")
    }

    if (-not (Test-Path -LiteralPath $RomZip -PathType Leaf)) {
        Write-NexCoreLog -Level "ERROR" -Message "ROM ZIP file not found: $RomZip"
        exit 1
    }

    $pyScript = Join-Path $PSScriptRoot "patch_tulip_dynamic_rom.py"
    if ($PSCmdlet.ShouldProcess($RomZip, "Patch dynamic partition metadata for Tulip")) {
        $pyCmd = $null
        if (-not $PreferPurePowerShell) {
            $pyCmd = Get-Command "python" -ErrorAction SilentlyContinue
            if (-not $pyCmd) { $pyCmd = Get-Command "py" -ErrorAction SilentlyContinue }
        }

        if ($pyCmd -and (Test-Path -LiteralPath $pyScript -PathType Leaf)) {
            Write-NexCoreLog -Level "INFO" -Message "Executing Python patcher on: $RomZip"
            $pyArgs = @($pyScript, $RomZip)
            if ($OutZip) { $pyArgs += $OutZip }
            if ($Force) { $pyArgs += "--force" }

            $prev = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                & $pyCmd.Source @pyArgs
                $pyExit = $LASTEXITCODE
            } finally {
                $ErrorActionPreference = $prev
            }

            $script:Sw.Stop()
            if ($pyExit -eq 0) {
                Write-NexCoreLog -Level "SUCCESS" -Message ("ROM patched successfully ({0:N1} ms). Ready to flash." -f $script:Sw.Elapsed.TotalMilliseconds)
                exit 0
            }
            Write-NexCoreLog -Level "ERROR" -Message "Patch failed with exit code $pyExit"
            exit $pyExit
        } else {
            Write-NexCoreLog -Level "INFO" -Message "Executing built-in .NET patcher on: $RomZip"
            Invoke-PureDotNetZipPatch -InputZip $RomZip -OutputZip $OutZip -AllowForce:$Force
            $script:Sw.Stop()
            Write-NexCoreLog -Level "SUCCESS" -Message ("ROM patched successfully ({0:N1} ms). Ready to flash." -f $script:Sw.Elapsed.TotalMilliseconds)
            exit 0
        }
    }

    $script:Sw.Stop()
    Write-NexCoreLog -Level "INFO" -Message ("Dry-run preview finished ({0:N1} ms)." -f $script:Sw.Elapsed.TotalMilliseconds)
    exit 0
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "ROM patcher failed: $($_.Exception.Message)"
    exit 1
}
