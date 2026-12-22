@echo off
setlocal enabledelayedexpansion
title Driver Restore Utility

:: --- Privilege Check ---
net session >nul 2>&1
if %errorLevel% NEQ 0 (
    echo [INFO] Requesting Administrator privileges...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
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

:: --- Execute Restore ---
echo [STATUS] Source Directory: %BACKUP_DIR%
echo [INFO] Restoring system drivers.
echo Please wait...
echo ---------------------------------------------------
pnputil /add-driver "%BACKUP_DIR%\*.inf" /subdirs /install
if !errorlevel! EQU 0 (
    echo ---------------------------------------------------
    echo [SUCCESS] Drivers restored successfully.
    echo [INFO] A system restart is recommended to apply changes.
) else (
    echo ---------------------------------------------------
    echo [ERROR] Driver restoration failed with exit code !errorlevel!.
)

:END
echo.
timeout /t 5
exit /b