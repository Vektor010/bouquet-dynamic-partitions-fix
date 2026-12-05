#Requires -Version 5.1
<#
.SYNOPSIS
    Builds tulip-post-rom-fix-patch.zip from patch_src/ with strict Unix LF verification.
#>
[CmdletBinding()]
param(
    [string]$OutputZip = ""
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path $PSScriptRoot -Parent
if ([string]::IsNullOrWhiteSpace($OutputZip)) {
    $OutputZip = Join-Path $repoRoot "tulip-post-rom-fix-patch.zip"
}
$srcRoot = Join-Path $repoRoot "patch_src"
$ubPath = Join-Path $srcRoot "META-INF\com\google\android\update-binary"
$usPath = Join-Path $srcRoot "META-INF\com\google\android\updater-script"

if (-not (Test-Path -LiteralPath $ubPath) -or -not (Test-Path -LiteralPath $usPath)) {
    throw "Missing patch_src files under '$srcRoot'."
}

# Normalize update-binary and updater-script to strict Unix LF
foreach ($p in @($ubPath, $usPath)) {
    $txt = [System.IO.File]::ReadAllText($p) -replace "`r`n", "`n"
    [System.IO.File]::WriteAllText($p, $txt, (New-Object System.Text.UTF8Encoding $false))
}

if (Test-Path -LiteralPath $OutputZip) {
    Remove-Item -LiteralPath $OutputZip -Force
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($OutputZip, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $ubPath, "META-INF/com/google/android/update-binary", [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $usPath, "META-INF/com/google/android/updater-script", [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
} finally {
    $zip.Dispose()
}

$info = Get-Item -LiteralPath $OutputZip
Write-Host ("Built {0} ({1} bytes)" -f $info.FullName, $info.Length) -ForegroundColor Green