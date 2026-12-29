@echo off
setlocal enabledelayedexpansion
title Driver Restore Utility

:: --- Privilege Check ---
net session >nul 2>&1
if %errorLevel% NEQ 0 (
    echo [INFO] Requesting Administrator privileges...
    powershell -NoProfile -Command "try { Start-Process -FilePath '%~f0' -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
    if !errorlevel! NEQ 0 (
        echo [WARN] Administrator elevation was cancelled or failed. Nothing was changed.
        pause
    )
    exit /b
)

:: --- Configuration ---
set "BACKUP_DIR=%SystemDrive%\Drivers Backup"
cls

echo ===================================================
echo               DRIVER RESTORE UTILITY               
echo ===================================================
echo.
:: --- Validate Backup Directory ---
if not exist "%BACKUP_DIR%" (
    echo [ERROR] Backup directory not found at: %BACKUP_DIR%
    echo [ERROR] Please ensure the backup folder exists before restoring.
    goto :END
)

dir /s /b "%BACKUP_DIR%\*.inf" >nul 2>&1
if !errorlevel! NEQ 0 (
    echo [WARN] No INF files found in backup directory.
    echo [WARN] Expected driver packages under: %BACKUP_DIR%
    goto :END
)

:: --- Confirmation ---
echo [STATUS] Source Directory: %BACKUP_DIR%
set /a INF_COUNT=0
for /r "%BACKUP_DIR%" %%F in (*.inf) do set /a INF_COUNT+=1
echo [WARN] %INF_COUNT% driver package^(s^) in this folder will be installed,
echo [WARN] including any older versions accumulated from earlier backups.
echo [WARN] Only continue if you trust every package in the folder.
choice /C YN /N /M "Install these drivers now? [Y/N] "
if !errorlevel! NEQ 1 (
    echo [INFO] Restore cancelled. Nothing was changed.
    goto :END
)

:: --- Execute Restore ---
echo [INFO] Restoring system drivers.
echo Please wait...
echo ---------------------------------------------------
pnputil /add-driver "%BACKUP_DIR%\*.inf" /subdirs /install
set "PNP_EXIT=!errorlevel!"
echo ---------------------------------------------------
if "%PNP_EXIT%"=="0" (
    echo [SUCCESS] Drivers restored successfully.
    echo [INFO] A system restart is recommended to apply changes.
) else if "%PNP_EXIT%"=="3010" (
    echo [SUCCESS] Drivers restored successfully.
    echo [INFO] Windows reports a restart is required ^(exit code 3010^).
    echo [INFO] Restart the computer to finish applying the drivers.
) else (
    echo [ERROR] Driver restoration failed with exit code %PNP_EXIT%.
)

:END
echo.
timeout /t 5
exit /b