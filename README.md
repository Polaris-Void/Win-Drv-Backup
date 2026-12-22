<div align="center">

English | [فارسی](README.FA.md)

</div>

# Windows Driver Backup & Restore Utility

A lightweight, automated Windows batch utility designed to back up and restore OEM drivers using native command-line tools (**DISM** and **PnPUtil**).

Zero third-party software required — 100% native, clean, and reliable.

The two scripts are **`Drivers Backup.bat`** and **`Drivers Restore.bat`**.

---

## ✨ Features

- **🛠️ 100% Native:** Relies exclusively on built-in Windows utilities (`DISM` and `PnPUtil`).
- **🔑 Auto-Elevation:** Automatically requests administrative privileges via UAC if not launched as Administrator.
- **📦 OEM Driver Isolation:** Backs up only installed third-party drivers, ignoring standard inbox Windows drivers to save disk space.
- **🔄 Batch Restoration:** Recursively installs and restores all drivers from subdirectories in a single operation.
- **🎨 Clean Terminal Output:** Formatted CLI interface with explicit status tags (`[INFO]`, `[SUCCESS]`, `[ERROR]`).
- **🛡️ Safe & Robust:** Built-in path validation, directory existence checks, and dynamic variable handling.

---

## 📋 System Requirements

- **Operating System:** Windows 8.1 / Windows 10 / Windows 11 (32-bit & 64-bit).
- **Permissions:** Administrator privileges (handled automatically).
- **PowerShell:** Required for automatic UAC elevation.

---

## 🚀 How to Use

### 1. Back Up Drivers
1. Run **`Drivers Backup.bat`** (double-click it).
2. Accept the UAC prompt if prompted.
3. The script will automatically export all OEM drivers into `C:\Drivers Backup`.

### 2. Restore Drivers
1. Ensure the driver backup directory is located at `C:\Drivers Backup`.
2. Run **`Drivers Restore.bat`**.
3. Accept the UAC prompt if prompted.
4. The script will recursively scan and install all `.inf` driver packages.
5. **Reboot your system** after the restoration is complete.

---

## 🔒 Removing the Windows Security Warnings

When you download these scripts from the internet, Windows attaches a hidden **"Mark of the Web"** flag to them. Because batch files carry no digital signature, that flag makes Windows show security popups before a script can start:

- A white **"Open File — Security Warning"** dialog that says the publisher is *Unknown*.
- A blue **SmartScreen** window (*"Windows protected your PC"* or *"SmartScreen can't be reached right now"*) with **Run** / **Don't Run** buttons.

These popups do **not** mean anything is wrong with the scripts — they appear for every unsigned file downloaded from the internet. The flag is stored *next to the file itself* (in an NTFS data stream), so no line of code inside a `.bat` can remove it; it has to be cleared from the file. Once it is cleared, both popups disappear and the scripts open with a plain double-click.

### Option A — before extracting the package (best: zero popups ever)

Windows passes the flag from the downloaded **`.zip`** on to every file it extracts. Clear it from the ZIP first and no file inside will ever carry it:

1. Right-click the downloaded `.zip` → **Properties** → tick **Unblock** at the bottom → **OK**.
2. Extract the package **after** that. Done — the white and blue popups never appear, not even once.

(Inside PowerShell the same step is `Unblock-File .\Polaris-Void-Remediation-2026-12-20.zip`.)

### Option B — after extracting: run `Unblock-All.cmd` once

If the package is already extracted, use the small helper shipped next to the script folders, **`Unblock-All.cmd`**:

1. Double-click **`Unblock-All.cmd`**.
2. Wait for `[SUCCESS] All scripts in this package are now unblocked.`
3. Double-click any script — the white and blue popups are gone.

It removes the flag from **every** `.bat` / `.cmd` file in the whole package (all utilities, not just this one), takes about a second, and touches nothing else. Note that the helper file itself was downloaded too, so its **first** run may show the white popup one final time — click **Run** there; that is the very last popup you will see.

### Manual alternatives

- **Per file:** right-click the `.bat` → **Properties** → tick **Unblock** at the bottom → **OK**.
- **PowerShell:** `Get-ChildItem -Path '.' -Recurse -Include *.bat,*.cmd -File | Unblock-File`

### Good to know

- `Unblock-All.cmd` needs **PowerShell 3.0 or newer** (built into Windows 8.1/10/11). On older systems use the per-file **Properties → Unblock** method.
- The popups only ever come back for files you download **again**. The helper does **not** disable SmartScreen, UAC, or any Windows security feature — it only clears the flag on the files you already have.
- **Administrator consent (UAC)** is a separate Windows mechanism: these driver tools genuinely need admin rights, so Windows will still show its standard *"Do you want to allow this app to make changes?"* prompt when a script self-elevates. That prompt is normal — the same one every software installer shows.
- The scripts are plain text: open any of them in Notepad before running if you want to see exactly what they do.

---

## ⚙️ Configuration

By default, drivers are backed up to and restored from:

C:\Drivers Backup
