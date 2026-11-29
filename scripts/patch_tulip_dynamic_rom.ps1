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

Write-Host "======================================================================" -ForegroundColor Cyan
Write-Host "  NexCore | Tulip Dynamic Partitions ROM Patcher v1.1" -ForegroundColor Cyan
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
    if (-not (Test-Path -LiteralPath $pyScript -PathType Leaf)) {
        Write-NexCoreLog -Level "ERROR" -Message "Patcher script missing: $pyScript"
        exit 1
    }

    if ($PSCmdlet.ShouldProcess($RomZip, "Patch dynamic partition metadata for Tulip")) {
        $pyCmd = Get-Command "python" -ErrorAction SilentlyContinue
        if (-not $pyCmd) { $pyCmd = Get-Command "py" -ErrorAction SilentlyContinue }
        if (-not $pyCmd) {
            Write-NexCoreLog -Level "ERROR" -Message "Python 3 is not installed or not in PATH! Install Python 3.8+."
            exit 1
        }

        Write-NexCoreLog -Level "INFO" -Message "Executing patch on: $RomZip"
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
    }

    $script:Sw.Stop()
    Write-NexCoreLog -Level "INFO" -Message ("Dry-run preview finished ({0:N1} ms)." -f $script:Sw.Elapsed.TotalMilliseconds)
    exit 0
} catch {
    Write-NexCoreLog -Level "ERROR" -Message "ROM patcher failed: $($_.Exception.Message)"
    exit 1
}
