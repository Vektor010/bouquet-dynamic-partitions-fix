# Safe native process and ADB wrapper for PowerShell 5.1.
# Never relies on $ErrorActionPreference="Stop" for native executables; checks ExitCode and stderr explicitly.

function Resolve-AdbPath {
    param([string]$WorkspaceRoot)
    $local = Join-Path $WorkspaceRoot "adb\adb.exe"
    if (Test-Path $local) { return $local }
    $cmd = Get-Command "adb.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw "adb.exe not found in '$local' or PATH."
}

function Invoke-NativeSafe {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [int]$TimeoutMs = 120000
    )

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $FilePath
    # Quote arguments safely for CreateProcess
    $escaped = foreach ($a in $Arguments) {
        if ($a -match '[\s"]') {
            '"' + ($a -replace '(\\*)"', '$1$1\"') + '"'
        } else {
            $a
        }
    }
    $psi.Arguments = ($escaped -join " ")
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi

    $outSb = New-Object System.Text.StringBuilder
    $errSb = New-Object System.Text.StringBuilder

    $outEvent = Register-ObjectEvent -InputObject $proc -EventName OutputDataReceived -Action {
        if ($null -ne $EventArgs.Data) { [void]$Event.MessageData.AppendLine($EventArgs.Data) }
    } -MessageData $outSb
    $errEvent = Register-ObjectEvent -InputObject $proc -EventName ErrorDataReceived -Action {
        if ($null -ne $EventArgs.Data) { [void]$Event.MessageData.AppendLine($EventArgs.Data) }
    } -MessageData $errSb

    [void]$proc.Start()
    $proc.BeginOutputReadLine()
    $proc.BeginErrorReadLine()

    $exited = $proc.WaitForExit($TimeoutMs)
    if (-not $exited) {
        try { $proc.Kill() } catch {}
        Unregister-Event -SourceIdentifier $outEvent.Name -ErrorAction SilentlyContinue
        Unregister-Event -SourceIdentifier $errEvent.Name -ErrorAction SilentlyContinue
        return [pscustomobject]@{
            ExitCode = -1
            TimedOut = $true
            StdOut   = $outSb.ToString()
            StdErr   = $errSb.ToString()
        }
    }

    # Flush async buffers
    $proc.WaitForExit()
    Unregister-Event -SourceIdentifier $outEvent.Name -ErrorAction SilentlyContinue
    Unregister-Event -SourceIdentifier $errEvent.Name -ErrorAction SilentlyContinue

    return [pscustomobject]@{
        ExitCode = $proc.ExitCode
        TimedOut = $false
        StdOut   = $outSb.ToString()
        StdErr   = $errSb.ToString()
    }
}

function Invoke-AdbCmd {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string[]]$Args,
        [int]$TimeoutMs = 120000
    )
    $fullArgs = @("-s", $Serial) + $Args
    return (Invoke-NativeSafe -FilePath $AdbPath -Arguments $fullArgs -TimeoutMs $TimeoutMs)
}

function Invoke-AdbShellChecked {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$Command,
        [int]$TimeoutMs = 120000
    )
    # Force stderr capture on device and propagate exact exit code via marker
    $wrapped = "($Command) 2>&1; echo __ADB_RC__=`$?"
    $res = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("shell", $wrapped) -TimeoutMs $TimeoutMs
    $remoteRc = $null
    $cleanLines = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($res.StdOut -split "`r?`n")) {
        if ($line -match '^__ADB_RC__=(\d+)$') {
            $remoteRc = [int]$Matches[1]
        } else {
            $cleanLines.Add($line)
        }
    }
    $effectiveRc = if ($res.TimedOut) { -1 } elseif ($res.ExitCode -ne 0) { $res.ExitCode } elseif ($null -ne $remoteRc) { $remoteRc } else { 255 }
    return [pscustomobject]@{
        ExitCode       = $effectiveRc
        AdbExitCode    = $res.ExitCode
        RemoteExitCode = $remoteRc
        TimedOut       = $res.TimedOut
        StdOut         = ($cleanLines -join "`n").TrimEnd()
        StdErr         = $res.StdErr.TrimEnd()
    }
}

function Push-DeviceScripts {
    param(
        [Parameter(Mandatory = $true)][string]$AdbPath,
        [Parameter(Mandatory = $true)][string]$Serial,
        [Parameter(Mandatory = $true)][string]$LocalDeviceDir,
        [string]$RemoteDir = "/data/local/tmp/tulip_bench"
    )
    $mk = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "mkdir -p $RemoteDir"
    if ($mk.ExitCode -ne 0) {
        throw "Failed to create remote directory ${RemoteDir}: rc=$($mk.ExitCode) $($mk.StdOut) $($mk.StdErr)"
    }

    $tmpLfDir = Join-Path $env:TEMP ("tulip_lf_" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $tmpLfDir | Out-Null
    $utf8NoBom = New-Object System.Text.UTF8Encoding $false
    try {
        $files = Get-ChildItem -Path $LocalDeviceDir -Filter "*.sh"
        foreach ($f in $files) {
            $raw = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
            $lf = $raw -replace "`r`n", "`n"
            $tmpFile = Join-Path $tmpLfDir $f.Name
            [System.IO.File]::WriteAllText($tmpFile, $lf, $utf8NoBom)
            $push = Invoke-AdbCmd -AdbPath $AdbPath -Serial $Serial -Args @("push", $tmpFile, "$RemoteDir/$($f.Name)")
            if ($push.ExitCode -ne 0) {
                throw "Failed pushing $($f.Name): rc=$($push.ExitCode) $($push.StdOut) $($push.StdErr)"
            }
        }
        $ch = Invoke-AdbShellChecked -AdbPath $AdbPath -Serial $Serial -Command "chmod 755 $RemoteDir/*.sh"
        if ($ch.ExitCode -ne 0) {
            throw "chmod 755 failed on ${RemoteDir}: $($ch.StdOut)"
        }
    } finally {
        Remove-Item -Recurse -Force $tmpLfDir -ErrorAction SilentlyContinue
    }
}

Export-ModuleMember -Function Resolve-AdbPath, Invoke-NativeSafe, Invoke-AdbCmd, Invoke-AdbShellChecked, Push-DeviceScripts
