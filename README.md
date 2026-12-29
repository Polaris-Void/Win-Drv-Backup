<div align="center">

English | [فارسی](README.FA.md)

# Win-Drv-Backup

**Export every installed driver before a reinstall — put them back after.**

Two batch scripts around built-in Windows tools: `Drivers Backup.bat` exports all third-party driver packages from the driver store with `DISM /export-driver` into `C:\Drivers Backup`; `Drivers Restore.bat` reinstalls them from there with `pnputil /add-driver ... /install`. Made for the classic moment: fresh Windows, no network driver, no way to download one.

[![offline 100%](https://img.shields.io/badge/offline-100%25-0b7d72)](#safety)
[![zero dependencies](https://img.shields.io/badge/dependencies-0-2ea44f)](#requirements)
[![no telemetry](https://img.shields.io/badge/telemetry-none-0b7d72)](#safety)
[![Persian and English](https://img.shields.io/badge/i18n-fa%20%C2%B7%20en-d4a72c)](#features)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache--2.0-blue)](#license)

</div>

---

## Features

- **Full driver-store export** via DISM — every third-party `.inf` package with its files
- **One-command restore** via `pnputil`, recursive over the backup folder
- **Self-elevating** — both scripts request UAC automatically
- Restore validates the backup folder exists and contains `.inf` files, shows the package count and asks for a `Y/N` confirmation before installing anything; answering `N` changes nothing
- Clear success/failure reporting with the tool's exit code; `3010` is reported as success with a restart required, not as a failure
- Cancelling the UAC prompt changes nothing, and the script says so

## Requirements

Windows 10/11 (DISM and pnputil are built in). Administrator rights are requested automatically. Enough free space on `C:` — driver backups commonly run to several GB.

## Usage

1. Before reinstalling Windows, run **`Win-Drv-Backup/Drivers Backup.bat`** and approve UAC.
2. Wait for DISM to finish; drivers land in `C:\Drivers Backup`.
3. ⚠️ **Copy `C:\Drivers Backup` to a USB drive or another disk** — a reinstall can wipe `C:`.
4. After reinstalling, copy the folder back to `C:\Drivers Backup`, run **`Win-Drv-Backup/Drivers Restore.bat`**, approve UAC, confirm with `Y` when asked, and restart when it finishes (required if it reports exit code `3010`).

## What it changes

<table width="100%">
<thead><tr><th align="left">Action</th><th align="left">What changes</th><th align="left">Undo</th></tr></thead>
<tbody>
<tr><td align="left">Backup</td><td align="left">Creates `C:\Drivers Backup` and exports driver packages into it; system unchanged</td><td align="left">Delete the folder</td></tr>
<tr><td align="left">Restore</td><td align="left">Installs every driver package found in `C:\Drivers Backup` into the driver store and devices</td><td align="left">Uninstall the device/driver in Device Manager; a restore point taken beforehand is the cleanest undo</td></tr>
</tbody></table>


## Safety

- ⚠️ **The backup is on `C:` by default.** If you reinstall Windows on that drive without copying it away first, the backup is gone exactly when you need it.
- ⚠️ Restore installs **everything** in the folder, including drivers older than what Windows Update would offer. Prefer it offline, right after setup, before Windows Update.
- Only third-party driver packages in the driver store are exported — inbox Microsoft drivers are not (Windows already has them).
- ⚠️ **Backups accumulate.** Running the backup again into the same folder keeps older driver versions next to the new ones — nothing is replaced or deleted — and Restore installs all of them. The backup script warns when the folder already contains packages; for a clean backup, rename or delete the old folder first, then run Backup again.
- A restart after restore is recommended; some devices only bind their driver then. Exit code `3010` means the restore succeeded and a restart is required.

## FAQ

**Does it back up my files or settings?**
No — drivers only. For user folders see the companion Win-User-Backup.

**Can I restore on a different PC?**
The packages will install, but drivers are hardware-specific; expect most to be irrelevant and a few to be exactly what a similar machine needs.

**DISM failed with an error code — now what?**
Check free space on `C:` first, then run the backup again; the script reports DISM's exit code for searching.

## License

Released under the [Apache License 2.0](LICENSE). See [SECURITY.md](SECURITY.md) for the security policy and disclaimer.
