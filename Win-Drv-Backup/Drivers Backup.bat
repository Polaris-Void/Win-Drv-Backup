@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Driver Backup Utility
:: Set while delayed expansion is still off, so "!" in %SystemDrive% stays literal.
set "BACKUP_DIR=%SystemDrive%\Drivers Backup"

:: --- Privilege Check ---
:: The script path is handed to PowerShell through an environment
:: variable, never interpolated into the command text, so a path
:: containing an apostrophe (or any other special character) cannot
:: break or alter the elevation command. Delayed expansion is still
:: off here, so "!" in the path is literal too. The "elevated"
:: argument marks the relaunched copy: if it still has no admin
:: rights, it reports that instead of requesting UAC forever.
net session >nul 2>&1
if not errorlevel 1 goto :ADMIN_OK
if "%~1"=="elevated" goto :ELEVATION_FAILED
echo [INFO] Requesting Administrator privileges...
set "POLARIS_SELF=%~f0"
:: Wait for the elevated copy and propagate its exit code, so a
:: caller checking this process sees the real result (0/1/2/3),
:: not an unconditional 0. Exit 1223 is a private sentinel for
:: "UAC was cancelled/failed" (mapped back to 1 below), so it is
:: not confused with the elevated copy itself exiting 1.
powershell -NoProfile -Command "try { $p=Start-Process -FilePath $env:POLARIS_SELF -ArgumentList 'elevated' -Verb RunAs -Wait -PassThru -ErrorAction Stop; $p.WaitForExit(); if ($null -eq $p.ExitCode) { exit 1 }; exit $p.ExitCode } catch { exit 1223 }"
set "ELEV_EXIT=%ERRORLEVEL%"
if "%ELEV_EXIT%"=="1223" goto :ELEVATION_CANCELLED
exit /b %ELEV_EXIT%

:ELEVATION_FAILED
echo [ERROR] Still not running as administrator after elevation.
echo [ERROR] Nothing was changed. Run this script as administrator manually.
pause
exit /b 1

:ELEVATION_CANCELLED
echo [WARN] Administrator elevation was cancelled or failed. Nothing was changed.
pause
exit /b 1

:ADMIN_OK
setlocal EnableExtensions EnableDelayedExpansion
set "RESULT=1"

cls

echo ===================================================
echo               DRIVER BACKUP UTILITY
echo ===================================================
echo.
echo [STATUS] Target Directory: %BACKUP_DIR%

:: --- Warn about accumulated older packages ---
set "EXISTING=0"
dir /s /b "%BACKUP_DIR%\*.inf" >nul 2>&1
if !errorlevel! EQU 0 (
    set "EXISTING=1"
    echo [WARN] The backup folder already contains driver packages.
    echo [WARN] Older versions are kept, not replaced, and Restore installs
    echo [WARN] every package in the folder. For a clean backup, cancel now,
    echo [WARN] rename or delete the old folder first, then run Backup again.
)

:: --- Confirmation (before anything is created or written) ---
if "%EXISTING%"=="1" (
    choice /C YN /N /M "Continue and add to the existing packages? [Y/N] "
) else (
    choice /C YN /N /M "Export third-party drivers to this folder now? [Y/N] "
)
if !errorlevel! NEQ 1 (
    echo [INFO] Backup cancelled. Nothing was changed.
    set "RESULT=2"
    goto :END
)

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
echo [INFO] Exporting third-party drivers.
echo Please wait...
echo ---------------------------------------------------
dism /online /export-driver /destination:"%BACKUP_DIR%"
set "DISM_EXIT=!errorlevel!"
echo ---------------------------------------------------
set /a INF_COUNT=0
for /r "%BACKUP_DIR%" %%F in (*.inf) do set /a INF_COUNT+=1
if "%DISM_EXIT%"=="0" (
    if "%INF_COUNT%"=="0" (
        echo [WARN] DISM finished, but no driver packages were exported.
        echo [WARN] This PC may have no third-party drivers to back up.
        set "RESULT=3"
    ) else (
        echo [SUCCESS] Drivers backed up successfully.
        echo [INFO] The backup folder now contains %INF_COUNT% INF file^(s^).
        set "RESULT=0"
    )
) else if "%DISM_EXIT%"=="3010" (
    if "%INF_COUNT%"=="0" (
        echo [WARN] DISM reported a restart is required ^(exit code 3010^), but
        echo [WARN] no driver packages were exported. This PC may have no
        echo [WARN] third-party drivers to back up.
        set "RESULT=3"
    ) else (
        echo [SUCCESS] Drivers backed up successfully.
        echo [INFO] Windows reports a restart is required ^(exit code 3010^).
        echo [INFO] The backup folder now contains %INF_COUNT% INF file^(s^).
        set "RESULT=0"
    )
) else (
    echo [ERROR] Driver export failed with exit code %DISM_EXIT%.
    set "RESULT=1"
)

:END
echo.
timeout /t 5
exit /b %RESULT%
