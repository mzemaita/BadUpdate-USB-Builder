<div align="center">

# BadUpdate USB Builder

**Prepares a USB drive for Xbox 360 homebrew, start to finish.**

Downloads the files, checks them, builds the right folder layout, copies it to the drive and verifies the copy.<br>
One PowerShell file, nothing to install.

![Version](https://img.shields.io/badge/version-1.7-4B7F16)
![Platform](https://img.shields.io/badge/platform-Windows-4B7F16)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-4B7F16)
![License](https://img.shields.io/badge/license-MIT-4B7F16)

<img src="screenshots/main.png" alt="BadUpdate USB Builder main window" width="640">

</div>

## Overview

[Bad Update](https://github.com/grimdoomer/Xbox360BadUpdate) and [ABadAvatar](https://github.com/bibarub/Xbox360BadUpdate) let an Xbox 360 on dashboard **2.0.17559.0** run homebrew from a USB drive, without opening the console. Setting up that drive by hand means collecting files from several projects and getting every folder right.

This tool does that part for you, and shows the steps for the console when it finishes.

## Features

| Feature | Description |
| --- | --- |
| **Guided setup** | Asks a few questions one page at a time, then builds the drive. |
| **Choice of exploit** | ABadAvatar 1.3 (starts at boot, no game needed), Bad Update 1.3 (through Rock Band Blitz), or both. |
| **Choice of payload** | XeUnshackle or FreeMyXe. With XeUnshackle, Aurora can start by itself. |
| **Extras** | XeXMenu, Aurora, the DashLaunch settings app, the official system update and the Rock Band 3 Deluxe mod. |
| **Updates** | Compares the drive with the newest releases, asks, then updates it and removes the files it replaced. |
| **Verified copies** | Checks downloads against known or published SHA-256 values where they exist, and reads files back from the drive after copying. |
| **Check drive** | Reports missing, misplaced or outdated files on a drive that is already set up. |

<table>
<tr>
<td width="50%"><img src="screenshots/guide-xbox.png" alt="Guided setup, questions about the console"></td>
<td width="50%"><img src="screenshots/guide-options.png" alt="Guided setup, choosing what goes on the drive"></td>
</tr>
</table>

<sub>Images show the window layout. Controls look slightly different on Windows.</sub>

## Getting started

1. Download [`BadUpdate-USB-Builder.ps1`](BadUpdate-USB-Builder.ps1) and save it to its own folder.
2. Right-click the file, choose **Properties**, select **Unblock** if it is shown, and click **OK**.
3. Right-click the file and choose **Run with PowerShell**, or run:

   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File .\BadUpdate-USB-Builder.ps1
   ```

4. Choose **Yes** when Windows asks for administrator rights.
5. Click **Guide me** and follow the pages.

Add `-Guide` to the command to open the guided setup straight away. **Desktop shortcut** in the window creates an icon for next time.

## Requirements

| Component | Requirement |
| --- | --- |
| Computer | Windows 10 or 11, with Windows PowerShell 5.1 or PowerShell 7 |
| Permissions | Administrator |
| USB drive | FAT32. The tool can format it. Drives over 32 GB get one 32 GB partition |
| Console | Xbox 360 on dashboard 2.0.17559.0, with a hard drive or built-in storage |
| 7-Zip | Only for the DashLaunch extra, on versions of Windows that cannot open `.7z` files |

## Before you use it

> [!WARNING]
> - **Keep the console offline whenever the exploit runs.** Going online can get it banned from Xbox Live, and a ban cannot be undone.
> - **Erase means erase.** The option wipes the whole USB disk. The tool lists what is on it and asks you to type `ERASE` first.
> - **Do not flash a modified NAND** or run anything that writes to it. That can permanently break a retail console.

The exploit is not permanent. The console returns to normal at every power-off.

## What it does to your files

- Nothing on the drive changes until the required files are downloaded and checked.
- Without the erase option, your other files stay. An edited `launch.ini` is never overwritten, and an unknown `default.xex` is backed up first.
- Updates only delete files the tool installed itself and that have not changed since. It keeps that list in `usb-builder.json` on the drive.
- Downloads are kept in `%LOCALAPPDATA%\BadUpdateUsbBuilder`.

## Credits

This tool only downloads and arranges the work of others. No third-party files or games are included in this repository.

- [Bad Update](https://github.com/grimdoomer/Xbox360BadUpdate) by grimdoomer
- [ABadAvatar](https://github.com/shutterbug2000/ABadAvatar) by shutterbug2000, and the [1.3 fork](https://github.com/bibarub/Xbox360BadUpdate) by bibarub
- [XeUnshackle](https://github.com/Byrom90/XeUnshackle) by Byrom90
- [FreeMyXe](https://github.com/FreeMyXe/FreeMyXe) by InvoxiPlayGames and contributors
- [360 Hack Pack](https://github.com/alex-free/360-hack-pack) by Alex Free, the source for Aurora and XeXMenu
- [Rock Band 3 Deluxe](https://rb3dx.milohax.org) by MiloHax
- [ConsoleMods Wiki](https://consolemods.org/wiki/Xbox_360:Bad_Update) for the setup guide

## License

Released under the [MIT License](LICENSE). Xbox and Xbox 360 are trademarks of Microsoft. This is an independent project, not affiliated with or endorsed by Microsoft or the projects above.

Use it at your own risk, and only with games and content you own.
