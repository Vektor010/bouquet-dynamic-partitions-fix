@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion

:: 1. Проверка прав Администратора (fltmc не зависит от службы LanmanServer)
fltmc >nul 2>&1
if %errorlevel% neq 0 goto :need_admin
goto :is_admin

:need_admin
if /i "%~1"=="--elevated" (
    echo [-] Не удалось получить права Администратора. Запустите файл вручную от имени Администратора.
    if /i not "%~2"=="--nopause" pause
    exit /b 1
)
echo [i] Требуются права Администратора для установки драйверов Windows...
set "SELF_PATH=%~f0"
powershell -NoProfile -Command "Start-Process -FilePath $env:SELF_PATH -ArgumentList '--elevated' -Verb RunAs"
exit /b

:is_admin
cd /d "%~dp0"
title Установка драйверов Fastboot и ADB для Redmi Note 6 Pro ^(Tulip^)

echo =====================================================================
echo    УСТАНОВКА ДРАЙВЕРОВ ADB И FASTBOOT ДЛЯ REDMI NOTE 6 PRO (TULIP)
echo =====================================================================
echo.

set "FAILED=0"

echo [*] Шаг 1/2: Установка официальных драйверов Xiaomi USB Driver...
call :install_driver "Xiaomi" "%~dp0xiaomi_usb_driver\android_winusb.inf"
echo.

echo [*] Шаг 2/2: Установка официальных драйверов Google USB Driver...
echo [i] Если Windows покажет окно безопасности для издателя Google LLC, нажмите "Установить".
call :install_driver "Google" "%~dp0google_usb_driver\android_winusb.inf"
echo.

echo =====================================================================
if "%FAILED%"=="0" (
    echo [УСПЕХ] Все драйверы Fastboot и ADB успешно установлены!
    echo         Теперь Windows автоматически распознает телефон в режимах:
    echo         - Fastboot ^(загрузчик^)
    echo         - Recovery ^(OrangeFox / TWRP^)
    echo         - Включенная система ^(ADB / Отладка по USB^)
) else (
    echo [!] Некоторые драйверы не установились автоматически.
    echo     Если устройство отображается с желтым знаком в Диспетчере устройств,
    echo     установите драйвер вручную через: Обновить драйвер -^> Выбрать на этом ПК.
)
echo =====================================================================
echo.
if /i not "%~1"=="--nopause" if /i not "%~2"=="--nopause" pause
exit /b %FAILED%

:install_driver
set "DRV_NAME=%~1"
set "DRV_INF=%~2"
if not exist "%DRV_INF%" (
    echo [-] Ошибка: Файл "%DRV_INF%" не найден!
    set "FAILED=1"
    exit /b 1
)
pnputil.exe /add-driver "%DRV_INF%" /install
set "RC=!errorlevel!"
if "!RC!"=="0" (
    echo [OK] Драйверы %DRV_NAME% успешно зарегистрированы в хранилище Windows!
    exit /b 0
)
if "!RC!"=="3010" (
    echo [OK] Драйверы %DRV_NAME% зарегистрированы ^(требуется перезагрузка^).
    exit /b 0
)
if "!RC!"=="259" (
    echo [OK] Драйверы %DRV_NAME% уже установлены и актуальны.
    exit /b 0
)
echo [!] Предупреждение: pnputil вернул код !RC! для драйвера %DRV_NAME%.
set "FAILED=1"
exit /b 1
