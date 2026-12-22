@echo off
setlocal enabledelayedexpansion
title Driver Backup Utility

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
echo               DRIVER BACKUP UTILITY                
echo ===================================================
echo.
echo [STATUS] Target Directory: %BACKUP_DIR%

:: --- Create Directory ---
if not exist "%BACKUP_DIR%" (
    echo [INFO] Creating backup directory...
    mkdir "%BACKUP_DIR%" >nul 2>&1
    if !errorlevel! NEQ 0 (
        echo [ERROR] Failed to create directory. Check permissions.
        goto :END
    )
)

:: --- Execute Backup ---
echo [INFO] Exporting system drivers.
echo Please wait...
echo ---------------------------------------------------
dism /online /export-driver /destination:"%BACKUP_DIR%"
if !errorlevel! EQU 0 (
    echo ---------------------------------------------------
    echo [SUCCESS] Drivers backed up successfully.
) else (
    echo ---------------------------------------------------
    echo [ERROR] Driver export failed with exit code !errorlevel!.
)

:END
echo.
timeout /t 5
exit /b