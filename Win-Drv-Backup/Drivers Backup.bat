@echo off
setlocal enabledelayedexpansion
title Driver Backup Utility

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

:: --- Warn about accumulated older packages ---
dir /s /b "%BACKUP_DIR%\*.inf" >nul 2>&1
if !errorlevel! EQU 0 (
    echo [WARN] The backup folder already contains driver packages.
    echo [WARN] Older versions are kept, not replaced, and Restore installs
    echo [WARN] every package in the folder. For a clean backup, rename or
    echo [WARN] delete the old folder first, then run Backup again.
)

:: --- Execute Backup ---
echo [INFO] Exporting system drivers.
echo Please wait...
echo ---------------------------------------------------
dism /online /export-driver /destination:"%BACKUP_DIR%"
set "DISM_EXIT=!errorlevel!"
echo ---------------------------------------------------
if "%DISM_EXIT%"=="0" (
    echo [SUCCESS] Drivers backed up successfully.
) else if "%DISM_EXIT%"=="3010" (
    echo [SUCCESS] Drivers backed up successfully.
    echo [INFO] Windows reports a restart is required ^(exit code 3010^).
) else (
    echo [ERROR] Driver export failed with exit code %DISM_EXIT%.
)

:END
echo.
timeout /t 5
exit /b