<div align="center">

# Xbox 360 BadUpdate USB

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="screenshots/logo-dark.png">
  <img src="screenshots/logo-light.png" alt="Xbox 360 BadUpdate USB logo" width="460">
</picture>

**Prepares a USB drive for Xbox 360 homebrew, start to finish.**

Downloads the files, checks them, builds the right folder layout, copies it to the drive and verifies the copy.<br>
One program, nothing to install.

![Version](https://img.shields.io/badge/version-2.0-4B7F16)
![Platform](https://img.shields.io/badge/platform-Windows-4B7F16)
![License](https://img.shields.io/badge/license-MIT-4B7F16)

<img src="screenshots/main.png" alt="BadUpdate USB Builder main window" width="640">

</div>

## Overview

[Bad Update](https://github.com/grimdoomer/Xbox360BadUpdate) and [ABadAvatar](https://github.com/bibarub/Xbox360BadUpdate) let an Xbox 360 on dashboard **2.0.17559.0** run homebrew from a USB drive, without opening the console. Setting up that drive by hand means collecting files from several projects and getting every folder right.

This tool does that part for you, and shows the steps for the console when it finishes.

The program itself is still called **BadUpdate USB Builder** in version 2.0.

## Features

| Feature | Description |
| --- | --- |
| **Guided setup** | Asks a few questions one page at a time, then builds the drive. |
| **Choice of exploit** | ABadAvatar 1.3 (starts at boot, no game needed), Bad Update 1.3 (through Rock Band Blitz), or both. |
| **Choice of payload** | XeUnshackle, XeUnshackle Max (beta, moves on without a button press) or FreeMyXe. |
| **Startup settings** | Choose what opens after the exploit: Aurora, XeXMenu, one of your own apps or the normal dashboard. Control from a PC is off on new drives and can be switched on here. |
| **Your own apps** | Add homebrew as a folder or `.zip`. It goes into `Applications` on the drive. |
| **Large drives** | Drives over 32 GB can be formatted as FAT32 at full size, up to 2 TB. |
| **Extras** | XeXMenu, Aurora, the DashLaunch settings app, the official system update and the Rock Band 3 Deluxe mod. |
| **Updates** | Tells you when a new version of this tool is out. Compares the drive with the newest releases, asks, then updates it and removes the files it replaced. |
| **Verified copies** | Checks downloads against known or published SHA-256 values where they exist, and reads files back from the drive after copying. |
| **Check drive** | Reports missing, misplaced or outdated files on a drive that is already set up. |

<table>
<tr>
<td width="50%"><img src="screenshots/guide.png" alt="Guided setup, first page"></td>
<td width="50%"><img src="screenshots/startup.png" alt="Startup settings window"></td>
</tr>
</table>

## Getting started

1. Download [`BadUpdate-USB-Builder.exe`](https://github.com/mzemaita/Xbox360-BadUpdate-USB/releases/latest/download/BadUpdate-USB-Builder.exe) (newest version).
2. Double-click it and choose **Yes** when Windows asks for administrator rights.
3. Click **Guide me** and follow the pages.

The program is not code-signed, so Windows SmartScreen may show "Windows protected your PC" the first time. Choose **More info**, then **Run anyway**.

**Desktop shortcut** in the window creates an icon for next time. Starting it with `-Guide` opens the guided setup straight away.

## Requirements

| Component | Requirement |
| --- | --- |
| Computer | Windows 10 or 11 |
| Permissions | Administrator |
| USB drive | FAT32. The tool can format it. Over 32 GB you choose full size or 32 GB |
| Console | Xbox 360 on dashboard 2.0.17559.0, with a hard drive or built-in storage |
| 7-Zip | Only for the DashLaunch extra, on versions of Windows that cannot open `.7z` files |

## Before you use it

> [!WARNING]
> - **Keep the console offline whenever the exploit runs.** Going online can get it banned from Xbox Live, and a ban cannot be undone.
> - **Erase means erase.** The option wipes the whole USB disk. The tool lists what is on it and asks you to type `ERASE` first.
> - **Full-size formatting is new in version 2.0.** If it causes trouble on your drive, choose 32 GB in the erase window instead.
> - **Do not flash a modified NAND** or run anything that writes to it. That can permanently break a retail console.

The exploit is not permanent. The console returns to normal at every power-off.

## What it does to your files

- Nothing on the drive changes until the required files are downloaded and checked.
- Without the erase option, your other files stay. An edited `launch.ini` is never overwritten, and an unknown `default.xex` is backed up first.
- Updates only delete files the tool installed itself and that have not changed since. It keeps that list in `usb-builder.json` on the drive.
- Downloads are kept in `%LOCALAPPDATA%\BadUpdateUsbBuilder`.

## Author

Created by [mzemaita](https://github.com/mzemaita).

## Credits

This tool only downloads and arranges the work of others. No third-party files or games are included in this repository.

- [Bad Update](https://github.com/grimdoomer/Xbox360BadUpdate) by grimdoomer
- [ABadAvatar](https://github.com/shutterbug2000/ABadAvatar) by shutterbug2000, and the [1.3 fork](https://github.com/bibarub/Xbox360BadUpdate) by bibarub
- [XeUnshackle](https://github.com/Byrom90/XeUnshackle) by Byrom90
- [XeUnshackle Max](https://github.com/klofi/XeUnshackle-Max) by klofi
- [FreeMyXe](https://github.com/FreeMyXe/FreeMyXe) by InvoxiPlayGames and contributors
- [360 Hack Pack](https://github.com/alex-free/360-hack-pack) by Alex Free, the source for Aurora and XeXMenu
- [Rock Band 3 Deluxe](https://rb3dx.milohax.org) by MiloHax
- [ConsoleMods Wiki](https://consolemods.org/wiki/Xbox_360:Bad_Update) for the setup guide

## License

Released under the [MIT License](LICENSE). Xbox and Xbox 360 are trademarks of Microsoft. This is an independent project, not affiliated with or endorsed by Microsoft or the projects above.

Use it at your own risk, and only with games and content you own.
