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
:: The admin test uses WindowsPrincipal, not "net session", so a
:: disabled Server service cannot block an already-elevated copy.
powershell -NoProfile -Command "if (([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { exit 0 } else { exit 1 }" >nul 2>&1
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

:: --- The backup path must be a folder, not a file ---
if exist "!BACKUP_DIR!" if not exist "!BACKUP_DIR!\" (
    echo [ERROR] "!BACKUP_DIR!" exists but is not a folder.
    echo [ERROR] Rename or delete that file first, then run Backup again.
    goto :END
)
powershell -NoProfile -Command "$i=Get-Item -LiteralPath $env:BACKUP_DIR -ErrorAction SilentlyContinue; if ($i -and ($i.Attributes -band [IO.FileAttributes]::ReparsePoint)) { Write-Host ('[WARN] The backup path is a link/junction to: ' + ($i.Target -join ', ')) }"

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
:: Export into a fresh staging folder first, so the fresh count is
:: only what THIS run exported -- never older packages already in
:: the backup folder (SUCCESS must not rest on stale INF files).
:: Staging lives inside the backup folder, so merging it up is a
:: same-volume move; if the merge fails, the packages stay in
:: staging (Restore's recursion still finds them) and the path is
:: reported instead of being silently lost.
set "STAGE_DIR=!BACKUP_DIR!\.export-!RANDOM!!RANDOM!"
mkdir "!STAGE_DIR!" >nul 2>&1
if not exist "!STAGE_DIR!\" (
    echo [ERROR] Failed to create the staging folder inside "!BACKUP_DIR!".
    goto :END
)
echo [INFO] Exporting third-party drivers.
echo Please wait...
echo ---------------------------------------------------
dism /online /export-driver /destination:"!STAGE_DIR!"
set "DISM_EXIT=!errorlevel!"
echo ---------------------------------------------------
set /a INF_FRESH=0
for /r "!STAGE_DIR!" %%F in (*.inf) do set /a INF_FRESH+=1
if "%DISM_EXIT%"=="0" goto :DISM_OK
if "%DISM_EXIT%"=="3010" goto :DISM_OK
echo [ERROR] Driver export failed with exit code %DISM_EXIT%.
if not "!INF_FRESH!"=="0" echo [WARN] Partial export remains in: !STAGE_DIR!
if "!INF_FRESH!"=="0" rmdir /s /q "!STAGE_DIR!" >nul 2>&1
goto :END

:DISM_OK
if not "!INF_FRESH!"=="0" goto :MERGE_EXPORT
echo [WARN] DISM finished, but no driver packages were exported this run.
echo [WARN] This PC may have no third-party drivers to back up. Any older
echo [WARN] packages already in the backup folder were left untouched.
rmdir /s /q "!STAGE_DIR!" >nul 2>&1
set "RESULT=3"
goto :END

:MERGE_EXPORT
robocopy "!STAGE_DIR!" "!BACKUP_DIR!" /E /MOVE /IS /IT /COPY:DAT /DCOPY:DAT /XJ /R:1 /W:1 /NP /NDL /NFL /NJH /NJS >nul 2>&1
set "MERGE_EXIT=!errorlevel!"
if !MERGE_EXIT! LSS 8 goto :MERGED
echo [ERROR] Exported packages could not be merged into "!BACKUP_DIR!".
echo [ERROR] They remain in: !STAGE_DIR!
goto :END

:MERGED
rmdir /s /q "!STAGE_DIR!" >nul 2>&1
set /a INF_COUNT=0
for /r "%BACKUP_DIR%" %%F in (*.inf) do set /a INF_COUNT+=1
echo [SUCCESS] Drivers backed up successfully.
if "%DISM_EXIT%"=="3010" echo [INFO] Windows reports a restart is required ^(exit code 3010^).
echo [INFO] Exported this run: !INF_FRESH! INF file^(s^).
echo [INFO] The backup folder now contains %INF_COUNT% INF file^(s^) in total.
set "RESULT=0"

:END
echo.
timeout /t 5 2>nul
exit /b %RESULT%
