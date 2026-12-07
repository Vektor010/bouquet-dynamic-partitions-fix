<#
.SYNOPSIS
    Диагностика, сбор логов, безопасная запись и откат раздела boot для Xiaomi Redmi Note 6 Pro (tulip).
.DESCRIPTION
    Совместим с Windows PowerShell 5.1 и PowerShell 7.
    Все вызовы adb/fastboot идут через Invoke-Native с проверкой кодов возврата и таймаутами.
    Коды выхода: 0 = успех, 1 = ошибка, 2 = отмена пользователем, 3 = таймаут.
.PARAMETER Action
    Режим работы скрипта: CollectLogs, FlashBoot, WatchBoot или Rollback.
.PARAMETER Serial
    Серийный номер целевого устройства (обязателен, если подключено более одного устройства).
.PARAMETER OutDir
    Каталог сохранения логов и session_manifest.json.
.PARAMETER BootImage
    Путь к образу boot.img для прошивки в режиме FlashBoot.
.PARAMETER BackupImage
    Путь к резервной копии boot.img для отката в режиме Rollback (сверяется с backups\manifest.json).
.PARAMETER StockBootImage
    Путь к заранее подготовленному стоковому boot.img (обязателен при FlashBoot в режиме fastboot).
.PARAMETER StockBootSha256
    Ожидаемый SHA-256 хэш образа StockBootImage (обязателен при FlashBoot в режиме fastboot).
.PARAMETER ExpectedProduct
    Ожидаемое точное имя продукта в fastboot (по умолчанию 'tulip', сравнение регистрозависимое).
.PARAMETER TimeoutSeconds
    Таймаут ожидания загрузки в режиме WatchBoot в секундах (по умолчанию 300).
.PARAMETER RebootAfter
    Автоматически перезагрузить устройство после FlashBoot или Rollback и запустить WatchBoot.
.PARAMETER FullBugreport
    Собрать полный архив adb bugreport в режиме CollectLogs (только в состоянии device).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet("CollectLogs", "FlashBoot", "WatchBoot", "Rollback")]
    [string]$Action = "CollectLogs",
    [string]$Serial = "",
    [string]$OutDir = "",
    [string]$BootImage = "",
    [string]$BackupImage = "",
    [string]$StockBootImage = "",
    [string]$StockBootSha256 = "",
    [string]$ExpectedProduct = "tulip",
    [int]$TimeoutSeconds = 300,
    [switch]$RebootAfter,
    [switch]$FullBugreport
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptVersion = "2.0.0"
$ScriptDir = $PSScriptRoot
$WorkspaceRoot = Split-Path -Parent $ScriptDir
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
$SessionTs = Get-Date -Format "yyyyMMdd_HHmmss"

if (-not $OutDir) {
    $OutDir = Join-Path (Join-Path $WorkspaceRoot "logs") ("diag_" + $SessionTs)
}
$BackupsDir = Join-Path $WorkspaceRoot "backups"
$BackupsManifestPath = Join-Path $BackupsDir "manifest.json"

function Write-Utf8NoBom {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][AllowEmptyString()][string]$Content
    )
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        [void][System.IO.Directory]::CreateDirectory($parent)
    }
    [System.IO.File]::WriteAllText($Path, $Content, $Utf8NoBom)
}

function Resolve-ToolPath {
    param(
        [Parameter(Mandatory = $true)][string]$LocalRelativePath,
        [Parameter(Mandatory = $true)][string]$FallbackCommand
    )
    $candidate = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir $LocalRelativePath))
    if (Test-Path -LiteralPath $candidate) {
        return $candidate
    }
    $found = Get-Command $FallbackCommand -ErrorAction SilentlyContinue
    if ($found) {
        return $found.Source
    }
    return $null
}

function Invoke-Native {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [int]$TimeoutMs = 60000
    )
    $prevErrorAction = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $FilePath
        $escaped = foreach ($arg in $Arguments) {
            if ($arg -match '[\s"]') {
                '"' + ($arg -replace '(\\*)"', '$1$1\"') + '"'
            } else {
                $arg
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
        [void]$proc.Start()

        $outTask = $proc.StandardOutput.ReadToEndAsync()
        $errTask = $proc.StandardError.ReadToEndAsync()

        $completed = $proc.WaitForExit($TimeoutMs)
        if (-not $completed) {
            try { $proc.Kill() } catch {}
            [void][System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 500)
            $partOut = if ($outTask.IsCompleted) { $outTask.Result } else { "" }
            $partErr = if ($errTask.IsCompleted) { $errTask.Result } else { "" }
            $timeoutMsg = "Таймаут выполнения команды ($TimeoutMs мс): $FilePath $($psi.Arguments)"
            $combinedTimeout = (@($partOut.TrimEnd("`r", "`n"), $partErr.TrimEnd("`r", "`n"), $timeoutMsg) | Where-Object { $_ -ne "" }) -join "`n"
            return [pscustomobject]@{
                Code     = -1
                TimedOut = $true
                Text     = $combinedTimeout
            }
        }

        [void][System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask), 1500)
        $stdOutText = if ($outTask.IsCompleted) { $outTask.Result.TrimEnd("`r", "`n") } else { "" }
        $stdErrText = if ($errTask.IsCompleted) { $errTask.Result.TrimEnd("`r", "`n") } else { "" }
        $merged = (@($stdOutText, $stdErrText) | Where-Object { -not [string]::IsNullOrEmpty($_) }) -join "`n"

        return [pscustomobject]@{
            Code     = $proc.ExitCode
            TimedOut = $false
            Text     = $merged
        }
    } finally {
        $ErrorActionPreference = $prevErrorAction
    }
}

function Ensure-AdbServerStarted {
    param([string]$AdbExe)
    if ([string]::IsNullOrWhiteSpace($AdbExe)) { return }
    if (-not (Get-Process -Name "adb" -ErrorAction SilentlyContinue)) {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $AdbExe
        $psi.Arguments = "start-server"
        $psi.UseShellExecute = $true
        $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
        $p = [System.Diagnostics.Process]::Start($psi)
        if ($p) { [void]$p.WaitForExit(10000) }
    }
}

function Invoke-Adb {
    param(
        [Parameter(Mandatory = $true)][string]$AdbExe,
        [string]$DeviceSerial = "",
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [int]$TimeoutMs = 60000
    )
    Ensure-AdbServerStarted -AdbExe $AdbExe
    $argList = New-Object 'System.Collections.Generic.List[string]'
    if (-not [string]::IsNullOrWhiteSpace($DeviceSerial)) {
        $argList.Add("-s")
        $argList.Add($DeviceSerial)
    }
    foreach ($item in $Arguments) {
        $argList.Add($item)
    }
    return (Invoke-Native -FilePath $AdbExe -Arguments $argList.ToArray() -TimeoutMs $TimeoutMs)
}

function Invoke-Fastboot {
    param(
        [Parameter(Mandatory = $true)][string]$FastbootExe,
        [string]$DeviceSerial = "",
        [Parameter(Mandatory = $true)][string[]]$Arguments,
        [int]$TimeoutMs = 60000
    )
    $argList = New-Object 'System.Collections.Generic.List[string]'
    if (-not [string]::IsNullOrWhiteSpace($DeviceSerial)) {
        $argList.Add("-s")
        $argList.Add($DeviceSerial)
    }
    foreach ($item in $Arguments) {
        $argList.Add($item)
    }
    return (Invoke-Native -FilePath $FastbootExe -Arguments $argList.ToArray() -TimeoutMs $TimeoutMs)
}

function Parse-DeviceListText {
    param(
        [AllowEmptyString()][string]$AdbText = "",
        [AllowEmptyString()][string]$FastbootText = ""
    )
    $list = New-Object 'System.Collections.Generic.List[object]'

    foreach ($rawLine in ($AdbText -split "`r?`n")) {
        $line = $rawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line -match '^List of devices attached' -or $line -match '^\* daemon') { continue }
        $reAdb = [regex]::Match($line, '^([^\s]+)\s+(device|recovery|sideload|unauthorized|offline|rescue)\b')
        if ($reAdb.Success) {
            $list.Add([pscustomobject]@{
                Id        = $reAdb.Groups[1].Value
                Mode      = $reAdb.Groups[2].Value
                Transport = "adb"
            })
        }
    }

    foreach ($rawLine in ($FastbootText -split "`r?`n")) {
        $line = $rawLine.Trim()
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $reFb = [regex]::Match($line, '^([^\s]+)\s+fastboot\b')
        if ($reFb.Success) {
            $list.Add([pscustomobject]@{
                Id        = $reFb.Groups[1].Value
                Mode      = "fastboot"
                Transport = "fastboot"
            })
        }
    }

    return $list.ToArray()
}

function Get-AllDevices {
    param(
        [string]$AdbExe,
        [string]$FastbootExe,
        [string]$FilterSerial = ""
    )
    $adbText = ""
    $fbText = ""

    if ($AdbExe) {
        $adbRes = Invoke-Adb -AdbExe $AdbExe -Arguments @("devices") -TimeoutMs 15000
        if ($adbRes.Code -ne 0) {
            throw "Ошибка выполнения 'adb devices' (код $($adbRes.Code)): $($adbRes.Text)"
        }
        $adbText = $adbRes.Text
    }

    if ($FastbootExe) {
        $fbRes = Invoke-Fastboot -FastbootExe $FastbootExe -Arguments @("devices") -TimeoutMs 15000
        if ($fbRes.Code -ne 0) {
            throw "Ошибка выполнения 'fastboot devices' (код $($fbRes.Code)): $($fbRes.Text)"
        }
        $fbText = $fbRes.Text
    }

    $all = @(Parse-DeviceListText -AdbText $adbText -FastbootText $fbText)
    if (-not [string]::IsNullOrWhiteSpace($FilterSerial)) {
        $all = @($all | Where-Object { $_.Id -ceq $FilterSerial })
    }
    return $all
}

function Resolve-SingleTargetDevice {
    param(
        [string]$AdbExe,
        [string]$FastbootExe,
        [string]$RequestedSerial = ""
    )
    $found = @(Get-AllDevices -AdbExe $AdbExe -FastbootExe $FastbootExe -FilterSerial $RequestedSerial)
    if ($found.Count -eq 0) {
        if (-not [string]::IsNullOrWhiteSpace($RequestedSerial)) {
            throw "Устройство с серийным номером '$RequestedSerial' не найдено ни в ADB, ни в Fastboot."
        }
        throw "Не обнаружено ни одного устройства в ADB или Fastboot."
    }
    if ($found.Count -gt 1) {
        $summary = ($found | ForEach-Object { "$($_.Id) ($($_.Mode))" }) -join ", "
        throw "Обнаружено несколько устройств ($summary). Выбор первого попавшегося запрещён — укажите -Serial явно."
    }

    $dev = $found[0]
    switch ($dev.Mode) {
        "offline" {
            throw "Устройство $($dev.Id) находится в состоянии 'offline'. Переподключите USB-кабель или перезапустите ADB-сервер."
        }
        "unauthorized" {
            throw "Устройство $($dev.Id) в состоянии 'unauthorized'. Подтвердите запрос отладки по USB на экране телефона."
        }
        "rescue" {
            Write-Host "[ВНИМАНИЕ] Устройство $($dev.Id) находится в режиме 'rescue'."
        }
        "sideload" {
            Write-Host "[ИНФО] Устройство $($dev.Id) находится в режиме 'sideload'."
        }
    }
    return $dev
}

function Add-ManifestStep {
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Steps,
        [Parameter(Mandatory = $true)][string]$Name,
        [int]$Code,
        [ValidateSet("OK", "FAIL", "SKIP")][string]$Status,
        [string]$Detail = ""
    )
    $Steps.Add([pscustomobject]@{
        name          = $Name
        code          = $Code
        status        = $Status
        timestamp_utc = (Get-Date).ToUniversalTime().ToString("o")
        detail        = $Detail
    })
}

function Test-BootImageHeader {
    param(
        [Parameter(Mandatory = $true)][string]$ImagePath,
        [Nullable[long]]$PartitionSizeBytes = $null
    )
    if (-not (Test-Path -LiteralPath $ImagePath)) {
        throw "Файл образа не найден: $ImagePath"
    }
    $bytes = [System.IO.File]::ReadAllBytes($ImagePath)
    if ($bytes.Length -lt 4096) {
        throw "Файл образа слишком мал ($($bytes.Length) байт < 4096 байт): $ImagePath"
    }
    $magic = [System.Text.Encoding]::ASCII.GetString($bytes, 0, 8)
    if ($magic -cne "ANDROID!") {
        throw "Некорректный заголовок образа: ожидался 'ANDROID!', получен '$magic'."
    }
    # Проверка полей заголовка AOSP boot_img_hdr (ПРОВЕРИТЬ НА УСТРОЙСТВЕ для нестандартных v3/v4 заголовков)
    $kernelSize = [BitConverter]::ToUInt32($bytes, 8)
    $headerVersion = [BitConverter]::ToUInt32($bytes, 40)
    if ($headerVersion -le 2) {
        $pageSize = [BitConverter]::ToUInt32($bytes, 36)
        if ($pageSize -notin @(2048, 4096, 8192, 16384)) {
            throw "Подозрительный размер страницы заголовка boot (page_size=$pageSize, header_version=$headerVersion)."
        }
        if ($kernelSize -eq 0) {
            throw "Некорректный образ boot: kernel_size равен 0 (header_version=$headerVersion)."
        }
    } elseif ($headerVersion -gt 4) {
        throw "Неподдерживаемая версия заголовка boot: header_version=$headerVersion."
    }

    if ($null -ne $PartitionSizeBytes -and $bytes.Length -gt $PartitionSizeBytes) {
        throw "Размер образа ($($bytes.Length) байт) превышает размер раздела boot ($PartitionSizeBytes байт)."
    }

    $sha256 = (Get-FileHash -LiteralPath $ImagePath -Algorithm SHA256).Hash.ToLowerInvariant()
    return [pscustomobject]@{
        Path          = $ImagePath
        SizeBytes     = [long]$bytes.Length
        Sha256        = $sha256
        HeaderVersion = $headerVersion
    }
}

function Save-BackupManifestEntry {
    param(
        [Parameter(Mandatory = $true)]$Entry
    )
    if (-not (Test-Path -LiteralPath $BackupsDir)) {
        [void][System.IO.Directory]::CreateDirectory($BackupsDir)
    }
    $entries = New-Object 'System.Collections.Generic.List[object]'
    if (Test-Path -LiteralPath $BackupsManifestPath) {
        $rawMan = [System.IO.File]::ReadAllText($BackupsManifestPath, [System.Text.Encoding]::UTF8)
        if (-not [string]::IsNullOrWhiteSpace($rawMan)) {
            $parsed = $rawMan | ConvertFrom-Json
            foreach ($it in @($parsed)) {
                $entries.Add($it)
            }
        }
    }
    $entries.Add($Entry)
    $jsonArr = ConvertTo-Json -InputObject @($entries.ToArray()) -Depth 6
    Write-Utf8NoBom -Path $BackupsManifestPath -Content $jsonArr
}

function Scan-LogAnomalies {
    param(
        [Parameter(Mandatory = $true)][string]$LogDir
    )
    $categories = @(
        [pscustomobject]@{ Name = "Kernel"; Note = ""; Patterns = @("Kernel panic", "BUG:", "Oops", "Unable to handle kernel") },
        [pscustomobject]@{ Name = "Crash"; Note = ""; Patterns = @("FATAL EXCEPTION", "Fatal signal", "Abort message") },
        [pscustomobject]@{ Name = "Process"; Note = ""; Patterns = @("Process .* has died", "am_proc_died", "am_kill", "lmkd") },
        [pscustomobject]@{ Name = "ANR"; Note = ""; Patterns = @("ANR in", "am_anr") },
        [pscustomobject]@{ Name = "Watchdog"; Note = ""; Patterns = @("Watchdog") },
        [pscustomobject]@{ Name = "Mount"; Note = ""; Patterns = @("Unable to mount", "failed to mount") },
        [pscustomobject]@{ Name = "Thermal"; Note = ""; Patterns = @("thermal", "shutdown") },
        [pscustomobject]@{ Name = "Selinux"; Note = "обычно шум"; Patterns = @("avc:\s*denied") }
    )

    $report = New-Object 'System.Collections.Generic.List[string]'
    $report.Add("=== СКАНЕР АНОМАЛИЙ ($SessionTs) ===")

    $files = @(Get-ChildItem -LiteralPath $LogDir -File -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -cne "summary_errors.txt" -and $_.Extension -cin @(".txt", ".log")
    })

    foreach ($cat in $categories) {
        $joinedPat = ($cat.Patterns | ForEach-Object { "($_)" }) -join "|"
        $totalCount = 0
        $sampleHits = New-Object 'System.Collections.Generic.List[string]'

        foreach ($f in $files) {
            $found = @(Select-String -LiteralPath $f.FullName -Pattern $joinedPat)
            $totalCount += $found.Count
            foreach ($hit in $found) {
                if ($sampleHits.Count -lt 20) {
                    $sampleHits.Add("$($f.Name):L$($hit.LineNumber): $($hit.Line)")
                }
            }
        }

        $noteSuffix = if ($cat.Note) { " ($($cat.Note))" } else { "" }
        $report.Add("")
        $report.Add("--- Категория: $($cat.Name)$noteSuffix | Совпадений: $totalCount ---")
        foreach ($s in $sampleHits) {
            $report.Add($s)
        }
    }

    $summaryPath = Join-Path $LogDir "summary_errors.txt"
    Write-Utf8NoBom -Path $summaryPath -Content (($report -join "`n") + "`n")
    Write-Host "[ИНФО] Сводка аномалий сохранена -> $summaryPath ($($report.Count) строк)"
    return $summaryPath
}

function Invoke-CollectLogsCore {
    param(
        [Parameter(Mandatory = $true)]$Device,
        [Parameter(Mandatory = $true)][string]$AdbExe,
        [Parameter(Mandatory = $true)][string]$TargetDir,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Steps,
        [switch]$CollectBugreport
    )
    if ($Device.Mode -in @("fastboot", "unauthorized", "offline")) {
        Add-ManifestStep -Steps $Steps -Name "collect_logs" -Code 1 -Status "FAIL" -Detail "Режим '$($Device.Mode)' не поддерживает ADB shell."
        throw "Сбор логов невозможен в режиме '$($Device.Mode)'."
    }

    if (-not (Test-Path -LiteralPath $TargetDir)) {
        [void][System.IO.Directory]::CreateDirectory($TargetDir)
    }

    if ($Device.Mode -eq "recovery") {
        $recLogPath = Join-Path $TargetDir "recovery.log"
        $pullRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("pull", "/tmp/recovery.log", $recLogPath) -TimeoutMs 30000
        if ($pullRes.Code -ne 0 -or -not (Test-Path -LiteralPath $recLogPath)) {
            $pullErr = "Не удалось скачать /tmp/recovery.log (код $($pullRes.Code)): $($pullRes.Text)"
            Write-Host "[ОШИБКА] $pullErr"
            Write-Utf8NoBom -Path (Join-Path $TargetDir "recovery_pull_error.txt") -Content $pullErr
            Add-ManifestStep -Steps $Steps -Name "pull_recovery_log" -Code $pullRes.Code -Status "FAIL" -Detail $pullErr
        } else {
            Add-ManifestStep -Steps $Steps -Name "pull_recovery_log" -Code 0 -Status "OK" -Detail $recLogPath
        }

        $dmRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", "if command -v timeout >/dev/null 2>&1; then timeout 15 dmesg; else dmesg; fi") -TimeoutMs 25000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "recovery_dmesg.txt") -Content $dmRes.Text
        Add-ManifestStep -Steps $Steps -Name "recovery_dmesg" -Code $dmRes.Code -Status $(if ($dmRes.Code -eq 0) { "OK" } else { "FAIL" }) -Detail "bytes=$($dmRes.Text.Length)"

        $psRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", "cat /sys/fs/pstore/* 2>&1") -TimeoutMs 15000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "pstore.txt") -Content $psRes.Text
        Add-ManifestStep -Steps $Steps -Name "pstore" -Code $psRes.Code -Status $(if ($psRes.Code -eq 0) { "OK" } else { "SKIP" }) -Detail "exit=$($psRes.Code)"

        $gpRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", "getprop") -TimeoutMs 15000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "getprop.txt") -Content $gpRes.Text
        Add-ManifestStep -Steps $Steps -Name "getprop" -Code $gpRes.Code -Status $(if ($gpRes.Code -eq 0) { "OK" } else { "FAIL" })

        $ldCmd = "if [ ! -e /dev/block/bootdevice/by-name/logdump ]; then echo 'Раздел logdump не найден (/dev/block/bootdevice/by-name/logdump отсутствует)'; exit 0; fi; mkdir -p /tmp/_m && mount -o ro /dev/block/bootdevice/by-name/logdump /tmp/_m && ls -laR /tmp/_m; umount /tmp/_m; rmdir /tmp/_m"
        $ldRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $ldCmd) -TimeoutMs 20000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "metadata_tree.txt") -Content $ldRes.Text
        Add-ManifestStep -Steps $Steps -Name "logdump_inspect" -Code $ldRes.Code -Status $(if ($ldRes.Code -eq 0) { "OK" } else { "FAIL" }) -Detail $ldRes.Text.Split("`n")[0]
    } else {
        $lcRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("logcat", "-b", "all", "-v", "threadtime", "-d") -TimeoutMs 45000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "logcat.txt") -Content $lcRes.Text
        Add-ManifestStep -Steps $Steps -Name "logcat" -Code $lcRes.Code -Status $(if ($lcRes.Code -eq 0) { "OK" } else { "FAIL" })

        $gpRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", "getprop") -TimeoutMs 15000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "getprop.txt") -Content $gpRes.Text
        Add-ManifestStep -Steps $Steps -Name "getprop" -Code $gpRes.Code -Status $(if ($gpRes.Code -eq 0) { "OK" } else { "FAIL" })

        $sysMetaCmd = "echo 'fingerprint='`$(getprop ro.build.fingerprint); echo 'security_patch='`$(getprop ro.build.version.security_patch); echo 'uname_r='`$(uname -r)"
        $metaRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $sysMetaCmd) -TimeoutMs 15000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "device_identity.txt") -Content $metaRes.Text
        Add-ManifestStep -Steps $Steps -Name "device_identity" -Code $metaRes.Code -Status $(if ($metaRes.Code -eq 0) { "OK" } else { "FAIL" })

        $dmCmd = "if command -v timeout >/dev/null 2>&1; then timeout 15 su -c dmesg 2>&1 || timeout 15 dmesg 2>&1; else su -c dmesg 2>&1 || dmesg 2>&1; fi"
        $dmRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $dmCmd) -TimeoutMs 25000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "dmesg.txt") -Content $dmRes.Text
        Add-ManifestStep -Steps $Steps -Name "dmesg" -Code $dmRes.Code -Status $(if ($dmRes.Code -eq 0) { "OK" } else { "FAIL" })

        $psCmd = "cat /sys/fs/pstore/* 2>&1 || su -c 'cat /sys/fs/pstore/* 2>&1'"
        $psRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $psCmd) -TimeoutMs 15000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "pstore.txt") -Content $psRes.Text
        Add-ManifestStep -Steps $Steps -Name "pstore" -Code $psRes.Code -Status $(if ($psRes.Code -eq 0) { "OK" } else { "SKIP" })

        $thmRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", "dumpsys thermalservice") -TimeoutMs 20000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "thermalservice.txt") -Content $thmRes.Text
        Add-ManifestStep -Steps $Steps -Name "dumpsys_thermalservice" -Code $thmRes.Code -Status $(if ($thmRes.Code -eq 0) { "OK" } else { "SKIP" })

        $batRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", "dumpsys battery") -TimeoutMs 15000
        Write-Utf8NoBom -Path (Join-Path $TargetDir "battery.txt") -Content $batRes.Text
        Add-ManifestStep -Steps $Steps -Name "dumpsys_battery" -Code $batRes.Code -Status $(if ($batRes.Code -eq 0) { "OK" } else { "FAIL" })

        if ($CollectBugreport) {
            $brZip = Join-Path $TargetDir ("bugreport_" + $SessionTs + ".zip")
            Write-Host "[ИНФО] Сбор полного adb bugreport (это может занять несколько минут)..."
            $brRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("bugreport", $brZip) -TimeoutMs 600000
            Add-ManifestStep -Steps $Steps -Name "adb_bugreport" -Code $brRes.Code -Status $(if ($brRes.Code -eq 0 -and (Test-Path -LiteralPath $brZip)) { "OK" } else { "FAIL" }) -Detail $brZip
        }
    }

    [void](Scan-LogAnomalies -LogDir $TargetDir)
    Write-Host "[ГОТОВО] Логи сохранены в $TargetDir"
}

function Invoke-WatchBootCore {
    param(
        [Parameter(Mandatory = $true)][string]$AdbExe,
        [string]$FastbootExe,
        [Parameter(Mandatory = $true)][string]$ExpectedSerial,
        [Parameter(Mandatory = $true)][int]$WaitSeconds,
        [Parameter(Mandatory = $true)][string]$LogTargetDir,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Steps
    )
    $start = Get-Date
    $transitions = 0
    $prevState = ""
    $recoveryTicks = 0

    Write-Host "[ИНФО] Ожидание загрузки устройства $ExpectedSerial (таймаут ${WaitSeconds}с)..."
    while (((Get-Date) - $start).TotalSeconds -lt $WaitSeconds) {
        $found = @(Get-AllDevices -AdbExe $AdbExe -FastbootExe $FastbootExe -FilterSerial $ExpectedSerial)
        $curState = if ($found.Count -eq 1) { $found[0].Mode } elseif ($found.Count -gt 1) { "multiple" } else { "missing" }
        if ($prevState -and $curState -cne $prevState) {
            $transitions++
        }
        $prevState = $curState
        $elapsed = [int]((Get-Date) - $start).TotalSeconds
        Write-Host ("[WatchBoot +{0}с] Состояние: {1}" -f $elapsed, $curState)

        if ($curState -eq "recovery") {
            $recoveryTicks++
            if ($recoveryTicks -ge 4 -and $elapsed -ge 30) {
                $msg = "Обнаружено зависание в режиме recovery (${recoveryTicks} проверок). Запуск CollectLogs..."
                Write-Host "[ОШИБКА] $msg"
                Add-ManifestStep -Steps $Steps -Name "watchboot" -Code 1 -Status "FAIL" -Detail $msg
                Invoke-CollectLogsCore -Device $found[0] -AdbExe $AdbExe -TargetDir $LogTargetDir -Steps $Steps
                return 1
            }
        } else {
            $recoveryTicks = 0
        }

        if ($transitions -ge 6) {
            $msg = "Обнаружены признаки bootloop (частые переключения состояний: $transitions)."
            Write-Host "[ОШИБКА] $msg"
            Add-ManifestStep -Steps $Steps -Name "watchboot" -Code 1 -Status "FAIL" -Detail $msg
            if ($curState -in @("device", "recovery")) {
                Invoke-CollectLogsCore -Device $found[0] -AdbExe $AdbExe -TargetDir $LogTargetDir -Steps $Steps
            }
            return 1
        }

        if ($curState -eq "device") {
            $bc = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $ExpectedSerial -Arguments @("shell", "getprop sys.boot_completed") -TimeoutMs 10000
            $ba = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $ExpectedSerial -Arguments @("shell", "getprop init.svc.bootanim") -TimeoutMs 10000
            if ($bc.Code -eq 0 -and $bc.Text.Trim() -eq "1" -and $ba.Code -eq 0 -and $ba.Text.Trim() -eq "stopped") {
                Write-Host "[УСПЕХ] Система загружена: boot_completed=1 и init.svc.bootanim=stopped за ${elapsed}с."
                Add-ManifestStep -Steps $Steps -Name "watchboot" -Code 0 -Status "OK" -Detail "boot_sec=$elapsed"
                return 0
            }
        }
        Start-Sleep -Seconds 3
    }

    $toMsg = "Превышен таймаут ожидания загрузки (${WaitSeconds}с)."
    Write-Host "[ТАЙМАУТ] $toMsg"
    Add-ManifestStep -Steps $Steps -Name "watchboot" -Code 3 -Status "FAIL" -Detail $toMsg
    $lastFound = @(Get-AllDevices -AdbExe $AdbExe -FastbootExe $FastbootExe -FilterSerial $ExpectedSerial)
    if ($lastFound.Count -eq 1 -and $lastFound[0].Mode -in @("device", "recovery")) {
        Invoke-CollectLogsCore -Device $lastFound[0] -AdbExe $AdbExe -TargetDir $LogTargetDir -Steps $Steps
    }
    return 3
}

function Invoke-FlashOrRollbackBoot {
    param(
        [Parameter(Mandatory = $true)]$Device,
        [Parameter(Mandatory = $true)][string]$ImageToWrite,
        [Parameter(Mandatory = $true)][bool]$IsRollback,
        [string]$AdbExe,
        [string]$FastbootExe,
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Steps,
        [Parameter(Mandatory = $true)][ref]$ManifestMeta
    )
    if (-not ($Device.Mode -in @("recovery", "fastboot"))) {
        throw "Запись boot разрешена только в режимах 'recovery' или 'fastboot' (текущий режим: $($Device.Mode))."
    }

    # При Rollback сверяем BackupImage с backups\manifest.json (п. 8.2)
    if ($IsRollback) {
        if ([string]::IsNullOrWhiteSpace($BackupImage) -or -not (Test-Path -LiteralPath $BackupImage)) {
            throw "Для отката необходимо указать существующий путь в -BackupImage."
        }
        if (-not (Test-Path -LiteralPath $BackupsManifestPath)) {
            throw "Не найден манифест бэкапов ($BackupsManifestPath). Откат без подтверждённого хэша запрещён."
        }
        $rbSha = (Get-FileHash -LiteralPath $BackupImage -Algorithm SHA256).Hash.ToLowerInvariant()
        $manList = ([System.IO.File]::ReadAllText($BackupsManifestPath, [System.Text.Encoding]::UTF8)) | ConvertFrom-Json
        $matchedBackup = @($manList | Where-Object { $_.backup_sha256 -eq $rbSha -or $_.stock_boot_sha256 -eq $rbSha })
        if ($matchedBackup.Count -eq 0) {
            Add-ManifestStep -Steps $Steps -Name "rollback_hash_verify" -Code 1 -Status "FAIL" -Detail "sha256=$rbSha не найден в $BackupsManifestPath"
            throw "Хэш файла отката ($rbSha) не совпадает ни с одной записью в $BackupsManifestPath."
        }
        Add-ManifestStep -Steps $Steps -Name "rollback_hash_verify" -Code 0 -Status "OK" -Detail "sha256=$rbSha"
    }

    $localBackupFile = ""
    $localBackupSha = ""
    $partSizeBytes = $null

    if ($Device.Mode -eq "recovery") {
        # 4.3 Определение размера раздела boot на устройстве
        $sizeCmd = "dev=`$(readlink -f /dev/block/bootdevice/by-name/boot 2>&1); [ -b `"`$dev`" ] || exit 1; bname=`$(basename `"`$dev`"); if [ -r `"/sys/class/block/`${bname}/size`" ]; then sec=`$(cat `"/sys/class/block/`${bname}/size`"); echo `$((sec * 512)); elif command -v blockdev >/dev/null 2>&1; then blockdev --getsize64 `"`$dev`"; else exit 2; fi"
        $szRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $sizeCmd) -TimeoutMs 15000
        $partSizeParsed = 0L
        if ($szRes.Code -ne 0 -or -not [long]::TryParse($szRes.Text.Trim(), [ref]$partSizeParsed) -or $partSizeParsed -le 0) {
            Add-ManifestStep -Steps $Steps -Name "get_boot_partition_size" -Code $szRes.Code -Status "FAIL" -Detail $szRes.Text
            throw "Не удалось определить размер раздела boot: $($szRes.Text)"
        }
        $partSizeBytes = $partSizeParsed
        Add-ManifestStep -Steps $Steps -Name "get_boot_partition_size" -Code 0 -Status "OK" -Detail "bytes=$partSizeBytes"

        # 6. Проверка образа до создания бэкапа и записи
        $imgInfo = Test-BootImageHeader -ImagePath $ImageToWrite -PartitionSizeBytes $partSizeBytes
        $ManifestMeta.Value.boot_image_sha256 = $imgInfo.Sha256
        Write-Host "[ИНФО] Образ проверен: размер=$($imgInfo.SizeBytes) байт, SHA256=$($imgInfo.Sha256)"
        Add-ManifestStep -Steps $Steps -Name "verify_boot_image" -Code 0 -Status "OK" -Detail "size=$($imgInfo.SizeBytes); sha256=$($imgInfo.Sha256)"

        if (-not $IsRollback) {
            $RemoteBackupPath = "/sdcard/boot_backup_" + $Device.Id + "_" + $SessionTs + ".img"
            $localBackupFile = Join-Path $BackupsDir ("boot_backup_" + $Device.Id + "_" + $SessionTs + ".img")

            # 4.2 Проверка свободного места на /sdcard
            $dfCmd = "[ -d /sdcard ] || exit 1; avail_kb=`$(df -k /sdcard | tail -n 1 | awk '{print `$4}'); echo `$((avail_kb * 1024))"
            $dfRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $dfCmd) -TimeoutMs 15000
            $freeBytes = 0L
            if ($dfRes.Code -ne 0 -or -not [long]::TryParse($dfRes.Text.Trim(), [ref]$freeBytes) -or $freeBytes -lt $partSizeBytes) {
                Add-ManifestStep -Steps $Steps -Name "check_sdcard_space" -Code $dfRes.Code -Status "FAIL" -Detail "free=$($dfRes.Text); need=$partSizeBytes"
                throw "Недостаточно места на /sdcard или не удалось проверить (доступно: $($dfRes.Text), требуется: $partSizeBytes байт)."
            }
            Add-ManifestStep -Steps $Steps -Name "check_sdcard_space" -Code 0 -Status "OK" -Detail "free=$freeBytes; need=$partSizeBytes"

            # 4.4-4.7 Бэкап dd -> sha256sum -> adb pull -> сверка размера и хэша
            if (-not $PSCmdlet.ShouldProcess($localBackupFile, "Создать резервную копию раздела boot в $localBackupFile")) {
                Write-Host "[WhatIf] Будет выполнен бэкап boot через /sdcard в $localBackupFile и запись $ImageToWrite"
                Add-ManifestStep -Steps $Steps -Name "backup_boot_whatif" -Code 0 -Status "SKIP" -Detail "WhatIf"
                return 0
            }

            $ddBakCmd = "if ! command -v sha256sum >/dev/null 2>&1; then echo 'ERROR: sha256sum unavailable'; exit 12; fi; dd if=/dev/block/bootdevice/by-name/boot of='$RemoteBackupPath' bs=1048576 conv=fsync 2>&1 && sync && sha256sum '$RemoteBackupPath'"
            $bakRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $ddBakCmd) -TimeoutMs 90000
            if ($bakRes.Code -ne 0) {
                Add-ManifestStep -Steps $Steps -Name "backup_boot_device" -Code $bakRes.Code -Status "FAIL" -Detail $bakRes.Text
                throw "Ошибка создания бэкапа boot на устройстве: $($bakRes.Text)"
            }
            $remShaMatch = [regex]::Match($bakRes.Text, '(?m)^([0-9a-fA-F]{64})\s+')
            if (-not $remShaMatch.Success) {
                Add-ManifestStep -Steps $Steps -Name "backup_boot_device" -Code 1 -Status "FAIL" -Detail $bakRes.Text
                throw "Не удалось получить SHA256 бэкапа через sha256sum: $($bakRes.Text)"
            }
            $remoteSha = $remShaMatch.Groups[1].Value.ToLowerInvariant()

            if (-not (Test-Path -LiteralPath $BackupsDir)) {
                [void][System.IO.Directory]::CreateDirectory($BackupsDir)
            }
            $pullBak = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("pull", $RemoteBackupPath, $localBackupFile) -TimeoutMs 90000
            if ($pullBak.Code -ne 0 -or -not (Test-Path -LiteralPath $localBackupFile)) {
                Add-ManifestStep -Steps $Steps -Name "backup_boot_pull" -Code $pullBak.Code -Status "FAIL" -Detail $pullBak.Text
                throw "Ошибка скачивания бэкапа boot на ПК: $($pullBak.Text)"
            }

            $localSize = (Get-Item -LiteralPath $localBackupFile).Length
            $localBackupSha = (Get-FileHash -LiteralPath $localBackupFile -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($localSize -ne $partSizeBytes -or $localBackupSha -cne $remoteSha) {
                Add-ManifestStep -Steps $Steps -Name "backup_boot_verify" -Code 1 -Status "FAIL" -Detail "localSize=$localSize/$partSizeBytes; sha=$localBackupSha/$remoteSha"
                throw "Контрольная проверка бэкапа провалена! Размер ($localSize vs $partSizeBytes) или SHA256 ($localBackupSha vs $remoteSha) не совпадают. Запись отменена."
            }
            $ManifestMeta.Value.backup_image_sha256 = $localBackupSha
            [void](Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", "rm -f '$RemoteBackupPath'") -TimeoutMs 15000)

            Save-BackupManifestEntry -Entry ([ordered]@{
                created_at_utc = (Get-Date).ToUniversalTime().ToString("o")
                serial         = $Device.Id
                mode           = "recovery"
                backup_path    = $localBackupFile
                backup_sha256  = $localBackupSha
                size_bytes     = $localSize
                flashed_image  = $ImageToWrite
                flashed_sha256 = $imgInfo.Sha256
            })
            Write-Host "[УСПЕХ] Бэкап boot создан и подтверждён (SHA256=$localBackupSha): $localBackupFile"
            Add-ManifestStep -Steps $Steps -Name "backup_boot_verify" -Code 0 -Status "OK" -Detail "path=$localBackupFile; sha256=$localBackupSha"
        }

        # 7.1-7.2 Подтверждение записи и ShouldProcess
        if (-not $PSCmdlet.ShouldProcess("boot ($($Device.Id))", "Записать образ $ImageToWrite в раздел boot (recovery)")) {
            Add-ManifestStep -Steps $Steps -Name "flash_boot_whatif" -Code 0 -Status "SKIP" -Detail "WhatIf"
            return 0
        }

        $expectedPrompt = "FLASH " + $Device.Id
        $userConfirm = Read-Host "ВНИМАНИЕ! Для записи раздела boot введите точно '$expectedPrompt'"
        if ($userConfirm -cne $expectedPrompt) {
            Write-Host "[ОТМЕНА] Ввод не совпал с '$expectedPrompt'. Запись отменена."
            Add-ManifestStep -Steps $Steps -Name "flash_confirm" -Code 2 -Status "SKIP" -Detail "Отмена пользователем"
            return 2
        }

        $RemoteWritePath = "/sdcard/boot_flash_" + $SessionTs + ".img"
        $pushRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("push", $ImageToWrite, $RemoteWritePath) -TimeoutMs 90000
        if ($pushRes.Code -ne 0) {
            Add-ManifestStep -Steps $Steps -Name "push_boot_image" -Code $pushRes.Code -Status "FAIL" -Detail $pushRes.Text
            throw "Не удалось отправить образ на /sdcard: $($pushRes.Text)"
        }

        $ddWriteCmd = "dd if='$RemoteWritePath' of=/dev/block/bootdevice/by-name/boot bs=1048576 conv=fsync 2>&1 && sync && rm -f '$RemoteWritePath'"
        $wrRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $ddWriteCmd) -TimeoutMs 90000
        if ($wrRes.Code -ne 0) {
            Add-ManifestStep -Steps $Steps -Name "write_boot_recovery" -Code $wrRes.Code -Status "FAIL" -Detail $wrRes.Text
            throw "Ошибка записи раздела boot: $($wrRes.Text)"
        }
        Add-ManifestStep -Steps $Steps -Name "write_boot_recovery" -Code 0 -Status "OK" -Detail "Образ записан"

        # 7.3 Read-back ровно SizeBytes байт и проверка SHA256 на устройстве (ПРОВЕРИТЬ НА УСТРОЙСТВЕ поддержку head -c)
        $rbCmd = "if ! command -v sha256sum >/dev/null 2>&1; then echo 'ERROR: sha256sum unavailable'; exit 12; fi; head -c $($imgInfo.SizeBytes) /dev/block/bootdevice/by-name/boot | sha256sum"
        $rbRes = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("shell", $rbCmd) -TimeoutMs 60000
        $rbMatch = [regex]::Match($rbRes.Text, '(?m)^([0-9a-fA-F]{64})\s*')
        if ($rbRes.Code -ne 0 -or -not $rbMatch.Success) {
            Add-ManifestStep -Steps $Steps -Name "readback_verify" -Code 1 -Status "FAIL" -Detail $rbRes.Text
            throw "Не удалось выполнить read-back проверку раздела boot: $($rbRes.Text)"
        }
        $actualBootSha = $rbMatch.Groups[1].Value.ToLowerInvariant()
        if ($actualBootSha -cne $imgInfo.Sha256) {
            Add-ManifestStep -Steps $Steps -Name "readback_verify" -Code 1 -Status "FAIL" -Detail "expected=$($imgInfo.Sha256); actual=$actualBootSha"
            $rollbackHint = if ($localBackupFile) { "Рекомендуется немедленный откат: .\tulip_diag.ps1 -Action Rollback -Serial $($Device.Id) -BackupImage `"$localBackupFile`"" } else { "Рекомендуется немедленный откат командой -Action Rollback!" }
            throw "КРИТИЧЕСКАЯ ОШИБКА: Read-back SHA256 ($actualBootSha) НЕ совпал с образом ($($imgInfo.Sha256))! $rollbackHint"
        }
        Write-Host "[УСПЕХ] Read-back проверка пройдена: SHA256 раздела boot совпадает с образом ($actualBootSha)."
        Add-ManifestStep -Steps $Steps -Name "readback_verify" -Code 0 -Status "OK" -Detail "sha256=$actualBootSha"
    } else {
        # Режим fastboot
        # 3. Точная регистрозависимая проверка product
        $prodRes = Invoke-Fastboot -FastbootExe $FastbootExe -DeviceSerial $Device.Id -Arguments @("getvar", "product") -TimeoutMs 15000
        if ($prodRes.Code -ne 0) {
            Add-ManifestStep -Steps $Steps -Name "fastboot_check_product" -Code $prodRes.Code -Status "FAIL" -Detail $prodRes.Text
            throw "Не удалось получить fastboot getvar product: $($prodRes.Text)"
        }
        $pm = [regex]::Match($prodRes.Text, '(?m)^product:\s*(\S+)\s*$')
        if (-not $pm.Success) {
            Add-ManifestStep -Steps $Steps -Name "fastboot_check_product" -Code 1 -Status "FAIL" -Detail $prodRes.Text
            throw "Не удалось распарсить product из ответа fastboot: $($prodRes.Text)"
        }
        $productValue = $pm.Groups[1].Value
        if ($productValue -cne $ExpectedProduct) {
            Add-ManifestStep -Steps $Steps -Name "fastboot_check_product" -Code 1 -Status "FAIL" -Detail "product='$productValue' != '$ExpectedProduct'"
            throw "Несовпадение устройства в fastboot: получено '$productValue', ожидалось '$ExpectedProduct'."
        }
        Add-ManifestStep -Steps $Steps -Name "fastboot_check_product" -Code 0 -Status "OK" -Detail "product=$productValue"

        # 5.3 Чтение partition-size:boot (ПРОВЕРИТЬ НА УСТРОЙСТВЕ точный формат hex/dec на tulip)
        $psRes = Invoke-Fastboot -FastbootExe $FastbootExe -DeviceSerial $Device.Id -Arguments @("getvar", "partition-size:boot") -TimeoutMs 15000
        if ($psRes.Code -ne 0) {
            Add-ManifestStep -Steps $Steps -Name "fastboot_partition_size" -Code $psRes.Code -Status "FAIL" -Detail $psRes.Text
            throw "Не удалось получить fastboot getvar partition-size:boot: $($psRes.Text)"
        }
        $psm = [regex]::Match($psRes.Text, '(?m)^partition-size:boot:\s*(0x[0-9a-fA-F]+|\d+)\s*$')
        if (-not $psm.Success) {
            Add-ManifestStep -Steps $Steps -Name "fastboot_partition_size" -Code 1 -Status "FAIL" -Detail $psRes.Text
            throw "Не удалось прочитать partition-size:boot из ответа fastboot: $($psRes.Text)"
        }
        $rawPartSz = $psm.Groups[1].Value
        $partSizeBytes = if ($rawPartSz.StartsWith("0x")) { [Convert]::ToInt64($rawPartSz, 16) } else { [long]$rawPartSz }
        Add-ManifestStep -Steps $Steps -Name "fastboot_partition_size" -Code 0 -Status "OK" -Detail "bytes=$partSizeBytes ($rawPartSz)"

        # 5.1-5.2 Обязательный стоковый бэкап и проверка его хэша в fastboot
        if (-not $IsRollback) {
            if ([string]::IsNullOrWhiteSpace($StockBootImage) -or [string]::IsNullOrWhiteSpace($StockBootSha256)) {
                throw "В режиме fastboot нельзя снять дамп boot напрямую. Обязательно укажите -StockBootImage и -StockBootSha256."
            }
            $stockInfo = Test-BootImageHeader -ImagePath $StockBootImage -PartitionSizeBytes $partSizeBytes
            if ($stockInfo.Sha256 -cne $StockBootSha256.Trim().ToLowerInvariant()) {
                Add-ManifestStep -Steps $Steps -Name "fastboot_stock_backup_verify" -Code 1 -Status "FAIL" -Detail "expected=$($StockBootSha256); actual=$($stockInfo.Sha256)"
                throw "Хэш -StockBootImage ($($stockInfo.Sha256)) не совпадает с -StockBootSha256 ($StockBootSha256)."
            }
            $ManifestMeta.Value.backup_image_sha256 = $stockInfo.Sha256
            Add-ManifestStep -Steps $Steps -Name "fastboot_stock_backup_verify" -Code 0 -Status "OK" -Detail "sha256=$($stockInfo.Sha256)"
        }

        $imgInfo = Test-BootImageHeader -ImagePath $ImageToWrite -PartitionSizeBytes $partSizeBytes
        $ManifestMeta.Value.boot_image_sha256 = $imgInfo.Sha256
        Add-ManifestStep -Steps $Steps -Name "verify_boot_image" -Code 0 -Status "OK" -Detail "size=$($imgInfo.SizeBytes); sha256=$($imgInfo.Sha256)"

        if (-not $PSCmdlet.ShouldProcess("boot ($($Device.Id))", "Прошить образ $ImageToWrite в раздел boot через fastboot")) {
            Write-Host "[WhatIf] Будет выполнена прошивка boot в fastboot образом $ImageToWrite (SHA256=$($imgInfo.Sha256))"
            Add-ManifestStep -Steps $Steps -Name "fastboot_flash_whatif" -Code 0 -Status "SKIP" -Detail "WhatIf"
            return 0
        }

        $expectedPrompt = "FLASH " + $Device.Id
        $userConfirm = Read-Host "ВНИМАНИЕ! Для прошивки boot в fastboot введите точно '$expectedPrompt'"
        if ($userConfirm -cne $expectedPrompt) {
            Write-Host "[ОТМЕНА] Ввод не совпал с '$expectedPrompt'. Запись отменена."
            Add-ManifestStep -Steps $Steps -Name "flash_confirm" -Code 2 -Status "SKIP" -Detail "Отмена пользователем"
            return 2
        }

        if (-not $IsRollback) {
            Save-BackupManifestEntry -Entry ([ordered]@{
                created_at_utc    = (Get-Date).ToUniversalTime().ToString("o")
                serial            = $Device.Id
                mode              = "fastboot"
                stock_boot_path   = $StockBootImage
                stock_boot_sha256 = $ManifestMeta.Value.backup_image_sha256
                size_bytes        = $imgInfo.SizeBytes
                flashed_image     = $ImageToWrite
                flashed_sha256    = $imgInfo.Sha256
            })
        }

        $flRes = Invoke-Fastboot -FastbootExe $FastbootExe -DeviceSerial $Device.Id -Arguments @("flash", "boot", $ImageToWrite) -TimeoutMs 60000
        if ($flRes.Code -ne 0) {
            Add-ManifestStep -Steps $Steps -Name "fastboot_flash_boot" -Code $flRes.Code -Status "FAIL" -Detail $flRes.Text
            throw "Ошибка выполнения fastboot flash boot: $($flRes.Text)"
        }
        $gvPost = Invoke-Fastboot -FastbootExe $FastbootExe -DeviceSerial $Device.Id -Arguments @("getvar", "partition-size:boot") -TimeoutMs 15000
        $fbNote = "Read-back в fastboot невозможен; проверка выполнена только по коду возврата fastboot flash. post_getvar_code=$($gvPost.Code)"
        Write-Host "[УСПЕХ] Прошивка boot в fastboot завершена. $fbNote"
        Add-ManifestStep -Steps $Steps -Name "fastboot_flash_boot" -Code 0 -Status "OK" -Detail $fbNote
    }

    # 9. Перезагрузка после записи + WatchBoot
    $doReboot = [bool]$RebootAfter
    if (-not $doReboot) {
        $ans = Read-Host "Запись boot завершена. Перезагрузить устройство и запустить WatchBoot? (y/n)"
        if ($ans -eq "y" -or $ans -eq "Y") { $doReboot = $true }
    }
    if ($doReboot) {
        if ($PSCmdlet.ShouldProcess($Device.Id, "Перезагрузить устройство и запустить WatchBoot")) {
            if ($Device.Mode -eq "fastboot") {
                $rb = Invoke-Fastboot -FastbootExe $FastbootExe -DeviceSerial $Device.Id -Arguments @("reboot") -TimeoutMs 20000
            } else {
                $rb = Invoke-Adb -AdbExe $AdbExe -DeviceSerial $Device.Id -Arguments @("reboot") -TimeoutMs 20000
            }
            if ($rb.Code -ne 0) {
                Add-ManifestStep -Steps $Steps -Name "reboot_after_flash" -Code $rb.Code -Status "FAIL" -Detail $rb.Text
                throw "Ошибка команды перезагрузки: $($rb.Text)"
            }
            Add-ManifestStep -Steps $Steps -Name "reboot_after_flash" -Code 0 -Status "OK"
            Start-Sleep -Seconds 5
            return (Invoke-WatchBootCore -AdbExe $AdbExe -FastbootExe $FastbootExe -ExpectedSerial $Device.Id -WaitSeconds $TimeoutSeconds -LogTargetDir $OutDir -Steps $Steps)
        }
    }

    return 0
}

# --- Основной блок выполнения с гарантированным формированием session_manifest.json ---
$stepsList = New-Object 'System.Collections.Generic.List[object]'
$manifestMeta = [ordered]@{
    boot_image_sha256   = $null
    backup_image_sha256 = $null
}
$manifest = [ordered]@{
    schema_version      = "1.0"
    script_version      = $ScriptVersion
    action              = $Action
    date_utc            = (Get-Date).ToUniversalTime().ToString("o")
    serial              = $Serial
    mode                = $null
    boot_image_sha256   = $null
    backup_image_sha256 = $null
    steps               = @()
    error               = $null
    exit_code           = 1
}

$exitCode = 1
$adbExe = $null
$fastbootExe = $null

try {
    if (-not (Test-Path -LiteralPath $OutDir)) {
        [void][System.IO.Directory]::CreateDirectory($OutDir)
    }

    $adbExe = Resolve-ToolPath -LocalRelativePath "..\adb\adb.exe" -FallbackCommand "adb"
    $fastbootExe = Resolve-ToolPath -LocalRelativePath "..\adb\fastboot.exe" -FallbackCommand "fastboot"
    if (-not $adbExe -and -not $fastbootExe) {
        throw "Не найдены ни adb.exe, ни fastboot.exe в ..\adb\ или PATH."
    }

    if ($Action -eq "WatchBoot") {
        if ([string]::IsNullOrWhiteSpace($Serial)) {
            $single = Resolve-SingleTargetDevice -AdbExe $adbExe -FastbootExe $fastbootExe -RequestedSerial ""
            $targetSerial = $single.Id
            $manifest.mode = $single.Mode
        } else {
            $targetSerial = $Serial
        }
        $manifest.serial = $targetSerial
        $exitCode = Invoke-WatchBootCore -AdbExe $adbExe -FastbootExe $fastbootExe -ExpectedSerial $targetSerial -WaitSeconds $TimeoutSeconds -LogTargetDir $OutDir -Steps $stepsList
    } else {
        $targetDev = Resolve-SingleTargetDevice -AdbExe $adbExe -FastbootExe $fastbootExe -RequestedSerial $Serial
        $manifest.serial = $targetDev.Id
        $manifest.mode = $targetDev.Mode
        Write-Host "[ИНФО] Выбрано устройство $($targetDev.Id) (режим: $($targetDev.Mode))."

        switch ($Action) {
            "CollectLogs" {
                Invoke-CollectLogsCore -Device $targetDev -AdbExe $adbExe -TargetDir $OutDir -Steps $stepsList -CollectBugreport:$FullBugreport
                $exitCode = 0
            }
            "FlashBoot" {
                if ([string]::IsNullOrWhiteSpace($BootImage)) {
                    throw "Для действия FlashBoot требуется параметр -BootImage."
                }
                $exitCode = Invoke-FlashOrRollbackBoot -Device $targetDev -ImageToWrite $BootImage -IsRollback $false -AdbExe $adbExe -FastbootExe $fastbootExe -Steps $stepsList -ManifestMeta ([ref]$manifestMeta)
            }
            "Rollback" {
                if ([string]::IsNullOrWhiteSpace($BackupImage)) {
                    throw "Для действия Rollback требуется параметр -BackupImage."
                }
                $exitCode = Invoke-FlashOrRollbackBoot -Device $targetDev -ImageToWrite $BackupImage -IsRollback $true -AdbExe $adbExe -FastbootExe $fastbootExe -Steps $stepsList -ManifestMeta ([ref]$manifestMeta)
            }
        }
    }
} catch {
    $manifest.error = $_.Exception.Message
    Write-Host "[ОШИБКА] $($manifest.error)"
    Add-ManifestStep -Steps $stepsList -Name "unhandled_error" -Code 1 -Status "FAIL" -Detail $manifest.error
    $exitCode = 1
} finally {
    if (-not (Test-Path -LiteralPath $OutDir)) {
        [void][System.IO.Directory]::CreateDirectory($OutDir)
    }
    $manifest.boot_image_sha256 = $manifestMeta.boot_image_sha256
    $manifest.backup_image_sha256 = $manifestMeta.backup_image_sha256
    $manifest.steps = @($stepsList.ToArray())
    $manifest.exit_code = $exitCode
    $manPath = Join-Path $OutDir "session_manifest.json"
    Write-Utf8NoBom -Path $manPath -Content ($manifest | ConvertTo-Json -Depth 8)
    Write-Host "[МАНИФЕСТ] Сохранён -> $manPath (exit_code=$exitCode)"
}

exit $exitCode
