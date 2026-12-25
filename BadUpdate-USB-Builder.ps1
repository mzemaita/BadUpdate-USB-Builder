<#
.SYNOPSIS
    BadUpdate USB Builder v1.7 - prepares a USB drive for Bad Update / ABadAvatar.

.DESCRIPTION
    Downloads the release files, checks them, lays them out in the folder structure
    the console expects, copies them to the USB drive and verifies the copy.

    Nothing on the USB drive is touched until every required file has been
    downloaded and verified.

    Projects used (all credit to their authors):
      Bad Update 1.3        https://github.com/grimdoomer/Xbox360BadUpdate
      ABadAvatar 1.3-beta   https://github.com/bibarub/Xbox360BadUpdate
      XeUnshackle 1.03      https://github.com/Byrom90/XeUnshackle
      FreeMyXe 1.2.1        https://github.com/FreeMyXe/FreeMyXe
      Aurora, XeXMenu       from the 360 Hack Pack, https://github.com/alex-free/360-hack-pack
      Rock Band 3 Deluxe    https://rb3dx.milohax.org (mod only, the game is not included)
      Setup guide           https://consolemods.org/wiki/Xbox_360:Bad_Update

.NOTES
    Windows PowerShell 5.1 or PowerShell 7 on Windows 10/11.
    The tool asks for administrator rights every time it starts.

.EXAMPLE
    powershell.exe -ExecutionPolicy Bypass -File .\BadUpdate-USB-Builder.ps1
#>
[CmdletBinding()]
param(
    # Loads the functions without opening the window (for testing).
    [switch]$LoadOnly,
    # Opens the guided setup straight away.
    [switch]$Guide,
    # Set by the tool when it restarts itself without a console window.
    [switch]$NoConsole
)

$AppName    = 'BadUpdate USB Builder'
$AppVersion = '1.7'

# ============================================================================
#  CORE - no GUI code in here. This block also runs in the background runspace.
# ============================================================================
$Core = {
    $ErrorActionPreference = 'Stop'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    # Windows PowerShell 5.1 may not offer TLS 1.2 by default.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    # ---- Package list ------------------------------------------------------
    # Sha256 set   = the download must match exactly.
    # Sha256 empty = the source publishes no hash; the actual one is logged.
    # Repo/Asset = where to look for a newer release. File, Urls and Sha256 describe the
    # tested version, which is used when there is nothing newer or the newer one is unusable.
    # Slice = only the needed byte range of a large GitHub release zip.
    # Browser = the site refuses scripts, so the default browser fetches the file.
    $HackPack = 'https://github.com/alex-free/360-hack-pack/releases/download/v1.0.5/360-hack-pack-v1.0.5-xeunshackle-ready-to-copy.zip'
    $Packages = @{
        Avatar = @{
            Title = 'ABadAvatar'; Version = 'avatar-v1.3-beta'; Repo = 'bibarub/Xbox360BadUpdate'; Asset = '^ABadAvatar.*\.zip$'; Prerelease = $true;
            Name = 'ABadAvatar 1.3-beta'; File = 'ABadAvatar_v1.3-beta.zip'
            Urls = @('https://github.com/bibarub/Xbox360BadUpdate/releases/download/avatar-v1.3-beta/ABadAvatar_v1.3-beta.zip')
            Sha256 = 'a94e0948a5f10aa288ba3a5909b55f90ae56c3cfa628b9d429e178737a0f1e35'
        }
        Blitz = @{
            Title = 'Bad Update'; Version = 'BadUpdate-v1.3'; Repo = 'grimdoomer/Xbox360BadUpdate'; Asset = '^Xbox360BadUpdate-Retail-USB.*\.zip$';
            Name = 'Bad Update 1.3'; File = 'Xbox360BadUpdate-Retail-USB-v1.3.zip'
            Urls = @('https://github.com/grimdoomer/Xbox360BadUpdate/releases/download/BadUpdate-v1.3/Xbox360BadUpdate-Retail-USB-v1.3.zip')
            Sha256 = 'cfd56bca11ec94bbb132a29633eeea82c0f02c016a83f9a8e6c9df2714dfe003'
        }
        XeUnshackle = @{
            Title = 'XeUnshackle'; Version = 'v1.03'; Repo = 'Byrom90/XeUnshackle'; Asset = '^XeUnshackle.*\.zip$';
            Name = 'XeUnshackle 1.03'; File = 'XeUnshackle-BETA-v1_03.zip'
            Urls = @('https://github.com/Byrom90/XeUnshackle/releases/download/v1.03/XeUnshackle-BETA-v1_03.zip')
            Sha256 = 'dfc8cbc8ed2ddb6d2f453a52ade2079d5f0d804bbd9a4635de00bcbd236f792c'
        }
        FreeMyXe = @{
            Title = 'FreeMyXe'; Version = '1.2.1'; Repo = 'FreeMyXe/FreeMyXe'; Asset = '^FreeMyXe.*\.zip$';
            Name = 'FreeMyXe 1.2.1'; File = 'FreeMyXe-1.2.1-xell-b1bb00b.zip'
            Urls = @('https://github.com/FreeMyXe/FreeMyXe/releases/download/1.2.1/FreeMyXe-1.2.1-xell-b1bb00b.zip')
            Sha256 = 'ab6688ad7bfb286a2e202c060561a6202038e936bacef2db8bef7b99bc4a2a6c'
        }
        XeXMenu = @{
            Name = 'XeXMenu 1.1'; File = 'XeXMenu_v1.1-LIVE.zip'
            Urls = @()
            Slice = @{ File = 'XeXMenu_1.1.slice'; Start = 373154291; End = 393107750; Sha256 = '5e615ebc91253c80f02a0812aac4f8a5b1cd3004e7efb4f4169a452055de2583' }
            Sha256 = ''
        }
        Aurora = @{
            Name = 'Aurora 0.7b.2'; File = 'Aurora_0.7b.2_-_Release_Package.rar'
            Urls = @()
            Slice = @{ File = 'Aurora_0.7b.2.slice'; Start = 1067863; End = 24908677; Sha256 = 'fd46878e40795741fe286450d4b2b656a16b876f43b7dab0e24f32dc5ae50235' }
            Sha256 = ''
        }
        DashLaunch = @{
            Name = 'DashLaunch app'; File = 'Dl30_badupdate.7z'
            Urls = @()
            Browser = 'https://consolemods.org/wiki/images/3/33/Dl30_badupdate.7z'
            Sha256 = ''
        }
        RB3DX = @{
            Title = 'Rock Band 3 Deluxe'; Version = ''; Repo = 'hmxmilohax/rock-band-3-deluxe'; Asset = '^RB3DX-Xbox\.zip$'; Rolling = $true
            Name = 'Rock Band 3 Deluxe'; File = 'RB3DX-Xbox.zip'
            # Rebuilt often by its authors, so there is no fixed hash. A saved copy is reused for two weeks.
            Urls = @('https://github.com/hmxmilohax/rock-band-3-deluxe/releases/download/nightly/RB3DX-Xbox.zip')
            Sha256 = ''; MaxAgeDays = 14
        }
        SysUpdate = @{
            Name = 'System update 17559'; File = 'SystemUpdate_17559_USB.zip'
            Urls = @(
                'https://download.microsoft.com/download/8/f/4/8f456817-e264-4207-9b95-6efc990fee98/SystemUpdate_17559_USB.zip',
                'https://download.microsoft.com/download/b/5/b/b5b2e1bc-a5c7-4e78-9518-e1c59ff738d0/SystemUpdate_17559_USB.zip')
            Slice = @{ File = 'SystemUpdate_17559.slice'; Start = 253294313; End = 369011197; Sha256 = '41b0d19ffcac5bcb2f9dffa8d20e9f43ae78cf473f7674b775e4bdeb2b277067' }
            Sha256 = ''
        }
    }

    # default.xex files we can recognise by hash.
    $KnownXex = @{
        '27dba1196f6d986d0de8a8e38325ca590c297be97a55d1288f66e96963ab7ec4' = 'FreeMyXe 1.2.1'
        '4260e707785fa2b90811fd2d1a4052ed6fb2dec752d554e58c87a282a4cfab19' = 'XeUnshackle 1.03'
        '11b760f32807b3ff57b6e11f55423dfa3811629e18dae292848fc334f16d29dc' = 'DEMO'
    }

    # Paths inside the drive (relative, joined with Join-Rel).
    $AvatarProfileDir = 'Content/E0002FF78DFBDE7B'
    $BlitzSave        = 'Content/0000000000000000/5841122D/00000001/DaTArrest_Xbox360BadUpdate'
    $XeXMenuFile      = 'Content/0000000000000000/C0DE9999/00080000/C0DE99990F586558'
    $CommonFiles = @('BadUpdatePayload/BadUpdateExploit-4thStage.bin', 'BadUpdatePayload/update_data.bin', 'BadUpdatePayload/xke_update.bin')
    $AvatarFiles = @(
        'BadUpdatePayload/BadUpdateExploit-Avatar-2ndStage.bin', 'BadUpdatePayload/BadUpdateExploit-Avatar-3rdStage.bin',
        'BadUpdatePayload/BadUpdateExploit-Avatar-Data.bin', 'BadUpdatePayload/GamerProfile.xex',
        "$AvatarProfileDir/FFFE07D1/00010000/E0002FF78DFBDE7B")
    $BlitzFiles = @(
        'BadUpdatePayload/BadUpdateExploit-2ndStage.bin', 'BadUpdatePayload/BadUpdateExploit-3rdStage.bin',
        'BadUpdatePayload/BadUpdateExploit-Data.bin', $BlitzSave)

    # User-editable files: an existing copy on the drive is never overwritten.
    $KeepFiles = @('launch.ini', 'BadUpdatePayload/FreeMyXe.ini')

    # ---- Small helpers -----------------------------------------------------
    function Write-XbLog {
        param($Sync, [string]$Text, [ValidateSet('Info', 'Good', 'Warn', 'Bad', 'Head')][string]$Kind = 'Info')
        $Sync.Queue.Enqueue(@{ Kind = $Kind; Text = $Text })
    }

    function Assert-NotCancelled { param($Sync) if ($Sync.Cancel) { throw 'Cancelled.' } }

    function Join-Rel {
        param([string]$Root, [string]$Rel)
        $p = $Root
        foreach ($part in ($Rel -split '[\\/]')) { if ($part) { $p = [IO.Path]::Combine($p, $part) } }
        $p
    }

    function Get-Sha256 { param([string]$Path) (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }

    # Reads a file straight from the device. A normal read right after a copy can be
    # answered from Windows' memory cache and would miss a failing USB stick.
    if (-not ('XbUsb.RawRead' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using Microsoft.Win32.SafeHandles;
namespace XbUsb {
    public static class RawRead {
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern SafeFileHandle CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern bool ReadFile(SafeFileHandle h, IntPtr buf, int count, out int read, IntPtr overlapped);
        public static string Sha256(string path) {
            const int Size = 1048576, Align = 65536;
            IntPtr raw = Marshal.AllocHGlobal(Size + Align);
            try {
                IntPtr buf = new IntPtr((raw.ToInt64() + Align - 1) / Align * Align);
                byte[] chunk = new byte[Size];
                // GENERIC_READ, FILE_SHARE_READ, OPEN_EXISTING, FILE_FLAG_NO_BUFFERING
                using (SafeFileHandle h = CreateFileW(path, 0x80000000, 1, IntPtr.Zero, 3, 0x20000000, IntPtr.Zero)) {
                    if (h.IsInvalid) throw new Win32Exception(Marshal.GetLastWin32Error());
                    using (SHA256 sha = SHA256.Create()) {
                        while (true) {
                            int n;
                            if (!ReadFile(h, buf, Size, out n, IntPtr.Zero)) throw new Win32Exception(Marshal.GetLastWin32Error());
                            if (n == 0) break;
                            Marshal.Copy(buf, chunk, 0, n);
                            sha.TransformBlock(chunk, 0, n, null, 0);
                            if (n < Size) break;
                        }
                        sha.TransformFinalBlock(chunk, 0, 0);
                        return BitConverter.ToString(sha.Hash).Replace("-", "").ToLowerInvariant();
                    }
                }
            } finally { Marshal.FreeHGlobal(raw); }
        }
    }
}
'@
    }

    function Format-Size {
        param([double]$Bytes)
        if ($Bytes -ge 1GB) { '{0:N1} GB' -f ($Bytes / 1GB) }
        elseif ($Bytes -ge 1MB) { '{0:N1} MB' -f ($Bytes / 1MB) }
        else { '{0:N0} KB' -f [Math]::Ceiling($Bytes / 1KB) }
    }

    function Invoke-XbExe {
        param([string]$Exe, [string]$Arguments)
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = $Exe; $psi.Arguments = $Arguments
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
        $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
        $p = [Diagnostics.Process]::Start($psi)
        $errTask = $p.StandardError.ReadToEndAsync()
        $out = $p.StandardOutput.ReadToEnd()
        $p.WaitForExit()
        [pscustomobject]@{ ExitCode = $p.ExitCode; Output = ($out + $errTask.Result).Trim() }
    }

    # ---- Download ----------------------------------------------------------
    function Test-ArchiveHeader {
        # Catches an HTML error page that was saved under an archive name.
        param([string]$Path)
        $buf = New-Object byte[] 4
        $fs = [IO.File]::OpenRead($Path)
        try { $n = $fs.Read($buf, 0, 4) } finally { $fs.Dispose() }
        if ($n -lt 4) { return $false }
        $sig = [BitConverter]::ToString($buf)
        switch ([IO.Path]::GetExtension($Path).ToLowerInvariant()) {
            '.zip' { return $sig -eq '50-4B-03-04' }
            '.slice' { return $sig -eq '50-4B-03-04' }
            '.rar' { return $sig -eq '52-61-72-21' }
            '.7z'  { return $sig -eq '37-7A-BC-AF' }
        }
        $true
    }

    function Save-Url {
        param($Sync, [string]$Url, [string]$Path, [string]$Label, [long]$Start = -1, [long]$End = -1)
        $part = "$Path.part"
        $req = [Net.HttpWebRequest]::Create($Url)
        $req.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) BadUpdateUsbBuilder'
        $req.Timeout = 30000; $req.ReadWriteTimeout = 60000
        if ($Start -ge 0) { $req.AddRange($Start, $End) }
        $resp = $req.GetResponse()
        try {
            if ($Start -ge 0 -and [int]$resp.StatusCode -ne 206) { throw 'The server did not send the requested part of the file.' }
            $total = $resp.ContentLength
            $in = $resp.GetResponseStream()
            $out = [IO.File]::Create($part)
            try {
                $buf = New-Object byte[] 131072
                $done = 0L
                while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
                    Assert-NotCancelled $Sync
                    $out.Write($buf, 0, $n)
                    $done += $n
                    if ($total -gt 0) {
                        $Sync.Percent = [int](100 * $done / $total)
                        $Sync.Status = "Downloading $Label - $(Format-Size $done) of $(Format-Size $total)"
                    } else { $Sync.Status = "Downloading $Label - $(Format-Size $done)" }
                }
            } finally { $out.Dispose(); $in.Dispose() }
            if ($total -gt 0 -and $done -ne $total) { throw 'The connection closed before the download finished.' }
        } finally {
            $resp.Close()
        }
        Move-Item -LiteralPath $part -Destination $Path -Force
    }

    # ---- Newest versions ---------------------------------------------------
    function Get-ReleaseList {
        param([string]$Repo)
        $h = @{ 'User-Agent' = 'BadUpdateUsbBuilder'; 'Accept' = 'application/vnd.github+json' }
        $list = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases?per_page=20" -Headers $h -TimeoutSec 15 -UseBasicParsing
        foreach ($i in $list) { $i }      # 5.1 returns the array as one object
    }

    function Get-LatestPackage {
        # A copy of the package entry that points at the newest release.
        # Rolling releases reuse one tag, so their version is the file's upload date.
        param([string]$Key)
        $pkg = $Packages[$Key]
        if (-not $pkg.Repo) { return $null }
        $best = $null; $bestDate = [datetime]::MinValue
        foreach ($rel in @(Get-ReleaseList $pkg.Repo)) {
            if ($rel.draft -or ($rel.prerelease -and -not $pkg.Prerelease)) { continue }
            $asset = @($rel.assets | Where-Object { $_.name -match $pkg.Asset -and $_.state -eq 'uploaded' }) | Select-Object -First 1
            if (-not $asset) { continue }
            if (-not "$($asset.browser_download_url)".StartsWith("https://github.com/$($pkg.Repo)/releases/download/", [StringComparison]::OrdinalIgnoreCase)) { continue }
            $date = ([datetime]$(if ($pkg.Rolling) { $asset.updated_at } else { $rel.published_at })).ToUniversalTime()
            if ($date -gt $bestDate) { $best = @{ Rel = $rel; Asset = $asset }; $bestDate = $date }
        }
        if (-not $best) { return $null }
        $new = $pkg.Clone()
        $new.Version = if ($pkg.Rolling) { $bestDate.ToString('yyyy-MM-dd') } else { "$($best.Rel.tag_name)" }
        $new.Sha256 = if ("$($best.Asset.digest)" -match '^sha256:([0-9a-fA-F]{64})$') { $Matches[1].ToLowerInvariant() } else { '' }
        # Same release as the tested one: keep the tested entry, including its hash.
        if (-not $pkg.Rolling -and $new.Version -eq $pkg.Version) { return $pkg }
        $new.File = [IO.Path]::GetFileName("$($best.Asset.name)")
        $new.Urls = @("$($best.Asset.browser_download_url)")
        $new.Name = "$($pkg.Title) $($new.Version)"
        $new.MaxAgeDays = 0
        $new.IsNew = $true
        $new
    }

    function Remove-OldDownloads {
        param($Sync, $Pkg, [string]$Key, [string]$Cache)
        if (-not $Pkg.IsNew) { return }
        $old = @(Get-ChildItem -LiteralPath $Cache -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $Packages[$Key].Asset -and $_.Name -ne $Pkg.File })
        foreach ($f in $old) { Remove-Item -LiteralPath $f.FullName -Force; Write-XbLog $Sync "Deleted the old download $($f.Name)." }
    }

    # ---- Record of what the tool put on the drive ----------------------------
    $ManifestName = 'usb-builder.json'

    function Read-Manifest {
        param([string]$Root)
        $m = @{}
        $path = Join-Path $Root $ManifestName
        if (-not (Test-Path -LiteralPath $path)) { return $m }
        try {
            $j = [IO.File]::ReadAllText($path) | ConvertFrom-Json
            foreach ($p in $j.Components.PSObject.Properties) {
                if (-not $Packages.ContainsKey($p.Name)) { continue }
                $files = @{}
                foreach ($f in @($p.Value.Files)) {
                    # Never trust a path from the drive that could point outside it.
                    if ($f -and $f.P -and "$($f.P)" -notmatch '(^|[\\/])\.\.([\\/]|$)|:|^[\\/]') { $files["$($f.P)"] = "$($f.H)" }
                }
                $m[$p.Name] = @{ Name = "$($p.Value.Name)"; Version = "$($p.Value.Version)"; Sha256 = "$($p.Value.Sha256)"; Files = $files }
            }
        } catch { $m = @{} }
        $m
    }

    function Write-Manifest {
        param([string]$Root, [hashtable]$Components)
        $c = [ordered]@{}
        foreach ($k in ($Components.Keys | Sort-Object)) {
            $x = $Components[$k]
            $files = @($x.Files.Keys | Sort-Object | ForEach-Object { [ordered]@{ P = $_; H = $x.Files[$_] } })
            $c[$k] = [ordered]@{ Name = $x.Name; Version = $x.Version; Sha256 = $x.Sha256; Files = $files }
        }
        $doc = [ordered]@{ Note = 'Written by BadUpdate USB Builder to know what is on this drive. Safe to delete.'; Built = (Get-Date -Format 's'); Components = $c }
        [IO.File]::WriteAllText((Join-Path $Root $ManifestName), ($doc | ConvertTo-Json -Depth 8))
    }

    # Fingerprints for drives made before the record existed.
    $KnownStage2 = @{
        Avatar = @{ File = 'BadUpdatePayload/BadUpdateExploit-Avatar-2ndStage.bin'; Sha256 = '56e3b4d74eddbb848c5cb308b34ae08511f799c62bbec3decfa399c4c2a0798a' }
        Blitz  = @{ File = 'BadUpdatePayload/BadUpdateExploit-2ndStage.bin'; Sha256 = '852e45553d14a47ec1b7413c57f1e4cdd45b11d92bfdbf75ff1342c1943cf02f' }
    }

    function Get-DriveVersions {
        # What is on the drive: key -> version ('' = there, but unknown version).
        param([string]$Root)
        $has = { param($rel) Test-Path -LiteralPath (Join-Rel $Root $rel) }
        $m = Read-Manifest $Root
        $v = @{}
        foreach ($k in 'Avatar', 'Blitz') {
            $marker = if ($k -eq 'Avatar') { "$AvatarProfileDir/FFFE07D1/00010000/E0002FF78DFBDE7B" } else { $BlitzSave }
            if (-not (& $has $marker)) { continue }
            $v[$k] = ''
            if ($m[$k]) { $v[$k] = $m[$k].Version }
            elseif (& $has $KnownStage2[$k].File) { if ((Get-Sha256 (Join-Rel $Root $KnownStage2[$k].File)) -eq $KnownStage2[$k].Sha256) { $v[$k] = $Packages[$k].Version } }
        }
        $xex = Join-Rel $Root 'BadUpdatePayload/default.xex'
        if (Test-Path -LiteralPath $xex) {
            $h = Get-Sha256 $xex
            foreach ($k in 'XeUnshackle', 'FreeMyXe') {
                if ($m[$k] -and $m[$k].Files['BadUpdatePayload/default.xex'] -eq $h) { $v[$k] = $m[$k].Version }
                elseif ($KnownXex[$h] -eq $Packages[$k].Name) { $v[$k] = $Packages[$k].Version }
            }
        }
        if (& $has 'RB3DX/default.xex') { $v['RB3DX'] = if ($m['RB3DX']) { $m['RB3DX'].Version } else { '' } }
        $v
    }

    function Invoke-XbCheck {
        # Layout check plus a version check. Sets Sync.Updates and Sync.UpdateOpt.
        param($Sync, $Opt)
        try {
            Write-XbLog $Sync "Checking $($Opt.Root)" 'Head'
            $Sync.Status = 'Checking the drive...'
            $res = @(Test-XbLayout $Opt.Root)
            foreach ($r in $res) { Write-XbLog $Sync $r.Text $r.Kind }
            $Sync.Problems = @($res | Where-Object { $_.Kind -eq 'Bad' }).Count
            $have = Get-DriveVersions $Opt.Root
            $updates = @(); $keys = @()
            if ($have.Count) { Write-XbLog $Sync 'Looking for newer versions' 'Head' }
            foreach ($k in 'Avatar', 'Blitz', 'XeUnshackle', 'FreeMyXe', 'RB3DX') {
                if (-not $have.ContainsKey($k)) { continue }
                Assert-NotCancelled $Sync
                $title = $Packages[$k].Title
                $Sync.Status = "Looking for a newer $title..."
                try { $new = Get-LatestPackage $k }
                catch {
                    Write-XbLog $Sync "Could not reach GitHub to look for updates: $($_.Exception.GetBaseException().Message)" 'Warn'
                    $Sync.Offline = $true
                    break
                }
                if (-not $new) { Write-XbLog $Sync "${title}: no release found to compare with." 'Warn'; continue }
                if ($have[$k] -and $have[$k] -eq $new.Version) { Write-XbLog $Sync "${title}: $($have[$k]) is the newest." 'Good'; continue }
                $was = if ($have[$k]) { $have[$k] } else { 'an unknown version' }
                Write-XbLog $Sync "${title}: the drive has $was, the newest is $($new.Version)." 'Warn'
                $updates += "${title}: $was -> $($new.Version)"; $keys += $k
            }
            if ($keys.Count) {
                $pay = @('XeUnshackle', 'FreeMyXe' | Where-Object { $have.ContainsKey($_) })[0]
                if (-not $pay) { Write-XbLog $Sync 'default.xex is not XeUnshackle or FreeMyXe, so updating from here is off. Choose one and click Build USB instead.' 'Warn' }
                elseif ($have.ContainsKey('Avatar') -or $have.ContainsKey('Blitz')) {
                    $Sync.Updates = $updates
                    $Sync.UpdateOpt = @{ Avatar = $have.ContainsKey('Avatar'); Blitz = $have.ContainsKey('Blitz'); Payload = $pay; Extras = @($keys | Where-Object { $_ -eq 'RB3DX' }) }
                }
            }
            $Sync.Success = $true
        } catch { $Sync.Error = $_.Exception.Message }
    }

    function Get-DownloadsFolder {
        $p = $null
        try { $p = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders').'{374DE290-123F-4565-9164-39C4925E467B}' } catch { $p = $null }
        if ($p) { [Environment]::ExpandEnvironmentVariables($p) } else { Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Downloads' }
    }

    function Open-InBrowser {
        # Through explorer.exe, so the browser does not run as administrator.
        param([string]$Url)
        Start-Process -FilePath (Join-Path $env:SystemRoot 'explorer.exe') -ArgumentList "`"$Url`""
    }

    function Get-ViaBrowser {
        # Opens the link in the default browser, waits for the file to land in the
        # Downloads folder and copies it from there.
        param($Sync, $Pkg, [string]$Path, [int]$WaitSeconds = 180)
        $dir = Get-DownloadsFolder
        $rx = '^' + [regex]::Escape([IO.Path]::GetFileNameWithoutExtension($Pkg.File)) + '( ?\(\d+\))?' + [regex]::Escape([IO.Path]::GetExtension($Pkg.File)) + '$'
        $find = { Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $rx -and $_.Length -gt 0 } | Sort-Object LastWriteTime -Descending | Select-Object -First 1 }
        $f = & $find
        if (-not $f) {
            Write-XbLog $Sync "$($Pkg.Name): opening the download in your browser. If it asks, choose Save or Keep."
            Open-InBrowser $Pkg.Browser
        }
        $stop = (Get-Date).AddSeconds($WaitSeconds); $last = -1
        while ((Get-Date) -lt $stop) {
            Assert-NotCancelled $Sync
            $Sync.Status = "Waiting for your browser to download $($Pkg.Name)... $([int]($stop - (Get-Date)).TotalSeconds)s"
            $f = & $find
            if ($f -and $f.Length -eq $last) {
                $ready = $false
                try { $ready = Test-ArchiveHeader $f.FullName } catch { $ready = $false }   # still being written
                if ($ready) {
                    Copy-Item -LiteralPath $f.FullName -Destination $Path -Force
                    Write-XbLog $Sync "$($Pkg.Name): picked up $($f.Name) from your Downloads folder." 'Good'
                    return
                }
            }
            $last = if ($f) { $f.Length } else { -1 }
            Start-Sleep -Seconds 1
        }
        throw 'the browser download did not arrive in time.'
    }

    function Get-Package {
        # Returns the path of a checked download. Tries, in order: files already here,
        # direct links, the GitHub slice, then the browser.
        param($Sync, [string]$Key, [string]$Cache, $Pkg)
        if (-not $Pkg) { $Pkg = $Packages[$Key] }
        $path = Join-Path $Cache $pkg.File
        $tries = @()
        foreach ($u in $pkg.Urls) { $tries += @{ Path = $path; Url = $u; Sha256 = $pkg.Sha256; Start = -1L; End = -1L } }
        if ($pkg.Slice) { $tries += @{ Path = (Join-Path $Cache $pkg.Slice.File); Url = $HackPack; Sha256 = $pkg.Slice.Sha256; Start = [long]$pkg.Slice.Start; End = [long]$pkg.Slice.End } }

        $saved = @(@{ Path = $path; Sha256 = $pkg.Sha256 })
        if ($pkg.Slice) { $saved += @{ Path = (Join-Path $Cache $pkg.Slice.File); Sha256 = $pkg.Slice.Sha256 } }
        foreach ($c in $saved) {
            if (-not (Test-Path -LiteralPath $c.Path)) { continue }
            if ($pkg.MaxAgeDays -and (Get-Item -LiteralPath $c.Path).LastWriteTime -lt (Get-Date).AddDays(-$pkg.MaxAgeDays)) { continue }
            if ($c.Sha256) { $ok = (Get-Sha256 $c.Path) -eq $c.Sha256 } else { $ok = Test-ArchiveHeader $c.Path }
            if ($ok) { Write-XbLog $Sync "$($pkg.Name): using the copy already downloaded."; return $c.Path }
            if ($pkg.IsNew) { Write-XbLog $Sync "$($pkg.Name): the saved copy is an older version, replacing it." }
            else { Write-XbLog $Sync "$($pkg.Name): the saved copy is damaged, downloading again." 'Warn' }
            Remove-Item -LiteralPath $c.Path -Force
        }

        foreach ($t in $tries) {
            Assert-NotCancelled $Sync
            try {
                Write-XbLog $Sync "$($pkg.Name): downloading from $(([Uri]$t.Url).Host)"
                Save-Url $Sync $t.Url $t.Path $pkg.Name $t.Start $t.End
                if (-not (Test-ArchiveHeader $t.Path)) { throw 'The site returned something that is not an archive.' }
                $hash = Get-Sha256 $t.Path
                if ($t.Sha256 -and $hash -ne $t.Sha256) { throw "SHA-256 does not match the known release (got $hash)." }
                if ($t.Sha256) { Write-XbLog $Sync "$($pkg.Name): SHA-256 verified." 'Good' }
                else { Write-XbLog $Sync "$($pkg.Name): no published hash to check. SHA-256 is $hash" }
                return $t.Path
            } catch {
                # An older saved copy that is still good beats nothing.
                if ($pkg.MaxAgeDays -and (Test-Path -LiteralPath $t.Path) -and -not $Sync.Cancel -and (Test-ArchiveHeader $t.Path)) {
                    if (Test-Path -LiteralPath "$($t.Path).part") { Remove-Item -LiteralPath "$($t.Path).part" -Force }
                    Write-XbLog $Sync "$($pkg.Name): could not check for a newer version, using the saved copy." 'Warn'
                    return $t.Path
                }
                foreach ($f in @($t.Path, "$($t.Path).part")) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force } }
                if ($Sync.Cancel) { throw 'Cancelled.' }
                Write-XbLog $Sync "$($pkg.Name): $($_.Exception.GetBaseException().Message)" 'Warn'
            }
        }
        $link = $HackPack
        if ($pkg.Urls.Count) { $link = $pkg.Urls[0] }
        if ($pkg.Browser) {
            $link = $pkg.Browser
            try { Get-ViaBrowser $Sync $pkg $path; return $path }
            catch { if ($Sync.Cancel) { throw 'Cancelled.' }; Write-XbLog $Sync "$($pkg.Name): $($_.Exception.Message)" 'Warn' }
        }
        if (-not $pkg.Urls.Count -and -not $pkg.Browser) { throw "$($pkg.Name) could not be downloaded from GitHub. Check the internet connection, then build again." }
        throw "$($pkg.Name) could not be downloaded. Download it in a browser from $link, save it as '$($pkg.File)' in the tool's downloads folder, then build again."
    }

    # ---- Extract -----------------------------------------------------------
    function Find-SevenZip {
        $list = @()
        foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) { if ($base) { $list += (Join-Path $base '7-Zip/7z.exe') } }
        foreach ($p in $list) { if (Test-Path -LiteralPath $p) { return $p } }
        $cmd = Get-Command '7z' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { return $cmd.Source }
        $null
    }

    function Expand-Slice {
        # A slice is a run of zip entries without the zip's index, so read them in order.
        param([string]$Archive, [string]$Dest)
        $br = New-Object IO.BinaryReader([IO.File]::OpenRead($Archive))
        try {
            $len = $br.BaseStream.Length
            while ($br.BaseStream.Position -lt $len) {
                if ($br.ReadUInt32() -ne 0x04034b50) { throw 'The downloaded file is damaged.' }
                [void]$br.ReadBytes(4)
                $method = $br.ReadUInt16()
                [void]$br.ReadBytes(8)
                $packed = [int]$br.ReadUInt32(); [void]$br.ReadUInt32()
                $nameLen = $br.ReadUInt16(); $extraLen = $br.ReadUInt16()
                $name = [Text.Encoding]::UTF8.GetString($br.ReadBytes($nameLen))
                [void]$br.ReadBytes($extraLen)
                $data = $br.ReadBytes($packed)
                $rel = $name.Substring($name.IndexOf('/') + 1)      # drop the pack's top folder
                if (($rel -split '[\\/]') -contains '..') { throw 'The downloaded file has an unsafe path in it.' }
                $to = Join-Rel $Dest $rel
                if ($name.EndsWith('/')) { [void][IO.Directory]::CreateDirectory($to); continue }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
                if ($method -eq 0) { [IO.File]::WriteAllBytes($to, $data); continue }
                if ($method -ne 8) { throw 'The downloaded file uses an unknown compression type.' }
                $ms = New-Object IO.MemoryStream(, $data)
                $in = New-Object IO.Compression.DeflateStream($ms, [IO.Compression.CompressionMode]::Decompress)
                $out = [IO.File]::Create($to)
                try { $in.CopyTo($out) } finally { $out.Dispose(); $in.Dispose(); $ms.Dispose() }
            }
        } finally { $br.Dispose() }
    }

    function Expand-Package {
        param([string]$Archive, [string]$Dest)
        New-Item -ItemType Directory -Path $Dest -Force | Out-Null
        if ([IO.Path]::GetExtension($Archive) -eq '.slice') { Expand-Slice $Archive $Dest; return }
        if ([IO.Path]::GetExtension($Archive) -eq '.zip') {
            [IO.Compression.ZipFile]::ExtractToDirectory($Archive, $Dest)
            return
        }
        # .rar / .7z: 7-Zip if installed, otherwise the tar.exe built into Windows
        # (recent Windows 11 builds can read both formats).
        $seven = Find-SevenZip
        if ($seven) { $r = Invoke-XbExe $seven "x -y `"-o$Dest`" `"$Archive`"" }
        else {
            $tar = if ($env:SystemRoot) { Join-Path $env:SystemRoot 'System32/tar.exe' } else { 'bsdtar' }
            if ($env:SystemRoot -and -not (Test-Path -LiteralPath $tar)) { throw 'Install 7-Zip (7-zip.org) to unpack this file, then build again.' }
            $r = Invoke-XbExe $tar "-xf `"$Archive`" -C `"$Dest`""
        }
        if ($r.ExitCode -ne 0) { throw "Could not unpack $([IO.Path]::GetFileName($Archive)). Install 7-Zip (7-zip.org), then build again." }
    }

    function Copy-Tree {
        # Copies the CONTENTS of Source into Dest, merging with what is there.
        param([string]$Source, [string]$Dest)
        New-Item -ItemType Directory -Path $Dest -Force | Out-Null
        foreach ($i in Get-ChildItem -LiteralPath $Source -Force) { Copy-Item -LiteralPath $i.FullName -Destination $Dest -Recurse -Force }
    }

    function Find-Item {
        param([string]$Root, [string]$Name, [switch]$Directory)
        Get-ChildItem -LiteralPath $Root -Recurse -Force -Directory:$Directory -File:(-not $Directory) |
            Where-Object { $_.Name -eq $Name } | Sort-Object { $_.FullName.Length } | Select-Object -First 1
    }

    function Copy-LargeFile {
        # Like Copy-Item, but it reports progress and can be cancelled.
        param($Sync, [string]$From, [string]$To, [string]$Label, [long]$Before, [long]$Total)
        if (Test-Path -LiteralPath $To) { (Get-Item -LiteralPath $To -Force).Attributes = 'Normal' }
        $in = [IO.File]::OpenRead($From)
        try {
            $out = [IO.File]::Create($To)
            try {
                $buf = New-Object byte[] 1048576
                $done = 0L
                while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
                    Assert-NotCancelled $Sync
                    $out.Write($buf, 0, $n)
                    $done += $n
                    $Sync.Percent = [int](100 * ($Before + $done) / [Math]::Max(1, $Total))
                    $Sync.Status = "Copying $Label - $(Format-Size $done) of $(Format-Size $in.Length)"
                }
                $out.Flush($true)
            } finally { $out.Dispose() }
        } finally { $in.Dispose() }
    }

    # ---- Staging: build the whole layout on the PC first ---------------------
    function Add-ToStage {
        param([string]$Key, [string]$Unpacked, [string]$Stage)
        $payload = Join-Path $Stage 'BadUpdatePayload'
        switch ($Key) {
            { $_ -in 'Avatar', 'Blitz', 'XeUnshackle' } {
                # The real root is wherever BadUpdatePayload sits; two of the zips wrap it in a folder.
                $dir = Find-Item $Unpacked 'BadUpdatePayload' -Directory
                if (-not $dir) { throw 'BadUpdatePayload folder not found in the archive.' }
                Copy-Tree $dir.Parent.FullName $Stage
                Get-ChildItem -LiteralPath $Stage -File -Filter 'README*' | Remove-Item -Force
            }
            'FreeMyXe' {
                $xex = Find-Item $Unpacked 'FreeMyXe.xex'
                if (-not $xex) { throw 'FreeMyXe.xex not found in the archive.' }
                New-Item -ItemType Directory -Path $payload -Force | Out-Null
                foreach ($f in Get-ChildItem -LiteralPath $xex.DirectoryName -File) {
                    if ($f.Extension -eq '.txt') { continue }
                    $name = if ($f.Name -eq 'FreeMyXe.xex') { 'default.xex' } else { $f.Name }
                    Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $payload $name) -Force
                }
            }
            'XeXMenu' {
                $f = Find-Item $Unpacked 'C0DE99990F586558'
                if (-not $f) { throw 'The XeXMenu package file was not found in the archive.' }
                $to = Join-Rel $Stage $XeXMenuFile
                New-Item -ItemType Directory -Path (Split-Path $to) -Force | Out-Null
                Copy-Item -LiteralPath $f.FullName -Destination $to -Force
                $data = Join-Path $f.DirectoryName 'C0DE99990F586558.data'
                if (Test-Path -LiteralPath $data) { Copy-Item -LiteralPath $data -Destination (Split-Path $to) -Recurse -Force }
            }
            'Aurora' {
                $x = Find-Item $Unpacked 'Aurora.xex'
                if (-not $x) { throw 'Aurora.xex not found in the archive.' }
                Copy-Tree $x.DirectoryName (Join-Path $Stage 'Aurora')
            }
            'DashLaunch' {
                $x = Find-Item $Unpacked 'default.xex'
                if (-not $x) { throw 'default.xex not found in the archive.' }
                Copy-Tree $x.DirectoryName (Join-Rel $Stage 'Applications/DashLaunch')
            }
            'RB3DX' {
                $x = Find-Item $Unpacked 'default.xex'
                if (-not $x -or -not (Test-Path -LiteralPath (Join-Path $x.DirectoryName 'gen'))) { throw 'The mod files were not found in the archive.' }
                Copy-Tree $x.DirectoryName (Join-Path $Stage 'RB3DX')
            }
            'SysUpdate' {
                $d = Find-Item $Unpacked '$SystemUpdate' -Directory
                if (-not $d) { throw '$SystemUpdate folder not found in the archive.' }
                Copy-Tree $d.FullName (Join-Path $Stage '$SystemUpdate')
            }
        }
    }

    function Set-LaunchDefault {
        # Fills in "Default =" only when it is blank, so a chosen dashboard is kept.
        param([string]$Path, [string]$Value)
        $enc = [Text.Encoding]::GetEncoding(28591)   # byte-for-byte round trip
        $text = [IO.File]::ReadAllText($Path, $enc)
        $rx = New-Object Text.RegularExpressions.Regex('^(Default[ \t]*=)[ \t]*(?=\r?$)', 'Multiline, IgnoreCase')
        if (-not $rx.IsMatch($text)) { return $false }
        $text = $rx.Replace($text, ('$1 ' + $Value), 1)
        [IO.File]::WriteAllText($Path, $text, $enc)
        $true
    }

    # ---- USB drives ----------------------------------------------------------
    function Get-XbUsbDrive {
        foreach ($d in @(Get-Disk | Where-Object { $_.BusType -eq 'USB' -and -not $_.IsBoot -and -not $_.IsSystem -and $_.Size -gt 0 } | Sort-Object Number)) {
            $base = @{
                DiskNumber = $d.Number; UniqueId = "$($d.UniqueId)"; Serial = "$($d.SerialNumber)".Trim()
                Path = "$($d.Path)"; Model = "$($d.FriendlyName)".Trim(); DiskSize = [long]$d.Size; Style = "$($d.PartitionStyle)"
            }
            $vols = @()
            $partErr = $null
            $parts = @(Get-Partition -DiskNumber $d.Number -ErrorAction SilentlyContinue -ErrorVariable partErr)
            foreach ($p in $parts) {
                if ("$($p.DriveLetter)" -match '[A-Za-z]') {
                    $v = Get-Volume -DriveLetter $p.DriveLetter -ErrorAction SilentlyContinue
                    if ($v) { $vols += $v }
                }
            }
            if ($vols.Count -eq 0) {
                # Only call a disk empty when Windows really reports no partitions on it.
                $state = if ($parts.Count) { "$($parts.Count) partition(s) Windows cannot open, may contain data" }
                         elseif ($d.PartitionStyle -eq 'RAW') { 'empty or not initialized' }
                         elseif ($partErr -and "$($partErr[0].CategoryInfo.Category)" -ne 'ObjectNotFound') { 'contents could not be read, may contain data' }
                         else { 'no partitions' }
                [pscustomobject]($base + @{ Letter = ''; Label = ''; FileSystem = ''; Free = 0L
                    Display = "Disk $($d.Number) - $($base.Model) - $(Format-Size $d.Size) - $state" })
            }
            foreach ($v in $vols) {
                $fs = if ($v.FileSystem) { $v.FileSystem } else { 'locked or unrecognized, may contain data' }
                [pscustomobject]($base + @{ Letter = "$($v.DriveLetter)"; Label = $v.FileSystemLabel; FileSystem = "$($v.FileSystem)"; Free = [long]$v.SizeRemaining
                    Display = "$($v.DriveLetter):  $($v.FileSystemLabel)  $($base.Model) - $(Format-Size $d.Size) - $fs" })
            }
        }
    }

    function Assert-SameDisk {
        # Disk numbers can be reused after a replug, so check identity right before use.
        param($Drive, [switch]$CheckLetter)
        $now = Get-Disk -Number $Drive.DiskNumber -ErrorAction SilentlyContinue
        if (-not $now) { throw 'The USB drive is no longer connected.' }
        if ($now.IsBoot -or $now.IsSystem -or $now.BusType -ne 'USB' -or [long]$now.Size -ne $Drive.DiskSize -or
            "$($now.UniqueId)" -ne $Drive.UniqueId -or "$($now.Path)" -ne $Drive.Path -or "$($now.SerialNumber)".Trim() -ne $Drive.Serial) {
            throw 'The disk is not the one you selected any more. Nothing was changed. Refresh the drive list and try again.'
        }
        if ($CheckLetter) {
            $p = Get-Partition -DriveLetter $Drive.Letter -ErrorAction SilentlyContinue
            if (-not $p -or $p.DiskNumber -ne $Drive.DiskNumber) { throw "Drive letter $($Drive.Letter): no longer belongs to the USB drive you selected. Nothing was changed. Refresh the drive list and try again." }
        }
    }

    function Get-DiskpartScript {
        param($Number, [long]$DiskSize)
        # A missing number must never turn into disk 0.
        if ("$Number" -notmatch '^\d+$') { throw 'No disk number was given. Nothing was changed.' }
        # Windows formats FAT32 only up to 32 GB, so larger drives get a 32 GB partition.
        $size = if ($DiskSize -gt 32000MB) { ' size=32000' } else { '' }
        @("select disk $Number", 'clean', 'convert mbr noerr', "create partition primary$size",
          'format fs=fat32 label=XBOX360 quick', 'assign noerr', 'exit') -join "`r`n"
    }

    function Format-XbDrive {
        param($Sync, $Drive)
        Write-XbLog $Sync 'If Windows offers to format the disk while this runs, cancel that prompt.'
        Write-XbLog $Sync "Erasing disk $($Drive.DiskNumber) ($($Drive.Model)) and formatting as FAT32 / MBR..." 'Head'
        $Sync.Status = 'Formatting the USB drive...'
        $script = [IO.Path]::GetTempFileName()
        try {
            [IO.File]::WriteAllText($script, (Get-DiskpartScript $Drive.DiskNumber $Drive.DiskSize), [Text.Encoding]::ASCII)
            Assert-SameDisk $Drive      # last thing before the erase
            $Sync.Touched = $true
            $r = Invoke-XbExe (Join-Path $env:SystemRoot 'System32\diskpart.exe') "/s `"$script`""
        } finally { Remove-Item -LiteralPath $script -Force -ErrorAction SilentlyContinue }
        if ($r.ExitCode -ne 0) { throw "Formatting failed. Diskpart said: $(($r.Output -split '\r?\n' | Where-Object { $_.Trim() } | Select-Object -Last 2) -join ' ')" }
        Update-HostStorageCache -ErrorAction SilentlyContinue
        foreach ($try in 1..20) {
            Start-Sleep -Milliseconds 750
            $p = Get-Partition -DiskNumber $Drive.DiskNumber -ErrorAction SilentlyContinue | Where-Object { "$($_.DriveLetter)" -match '[A-Za-z]' } | Select-Object -First 1
            if ($p) {
                $v = Get-Volume -DriveLetter $p.DriveLetter -ErrorAction SilentlyContinue
                if ($v -and $v.FileSystem -eq 'FAT32') { Write-XbLog $Sync "Formatted. The drive is $($p.DriveLetter):" 'Good'; return "$($p.DriveLetter):\" }
            }
        }
        throw 'The drive was formatted but Windows did not give it a drive letter. Unplug it, plug it back in, and build again without the erase option.'
    }

    # ---- Check a finished drive ----------------------------------------------
    function Test-XbLayout {
        param([string]$Root)
        $out = New-Object Collections.ArrayList
        function Add-Result { param($Kind, $Text) [void]$out.Add([pscustomobject]@{ Kind = $Kind; Text = $Text }) }
        $has = { param($rel) Test-Path -LiteralPath (Join-Rel $Root $rel) }

        if (-not (& $has 'BadUpdatePayload')) {
            Add-Result 'Bad' 'There is no BadUpdatePayload folder at the top level of the drive.'
            foreach ($d in Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue) {
                if (Test-Path -LiteralPath (Join-Path $d.FullName 'BadUpdatePayload')) { Add-Result 'Bad' "It is inside '$($d.Name)'. Move that folder's contents to the top level." }
            }
            return $out.ToArray()
        }

        foreach ($f in $CommonFiles) { if (-not (& $has $f)) { Add-Result 'Bad' "Missing: $f" } }

        $aMiss = @($AvatarFiles | Where-Object { -not (& $has $_) })
        $bMiss = @($BlitzFiles | Where-Object { -not (& $has $_) })
        if ($aMiss.Count -eq 0) { Add-Result 'Good' 'ABadAvatar 1.3 files are all in place.' }
        if ($bMiss.Count -eq 0) { Add-Result 'Good' 'Bad Update (Rock Band Blitz) files are all in place.' }
        $aProfile = & $has $AvatarProfileDir
        if ($aMiss.Count -gt 0 -and $aProfile) {
            if ($aMiss.Count -eq 4 -and (& $has 'BadUpdatePayload/BadUpdateExploit-2ndStage.bin')) { Add-Result 'Warn' 'This looks like the older ABadAvatar 1.0. Build again to upgrade it to 1.3.' }
            else { foreach ($m in $aMiss) { Add-Result 'Bad' "ABadAvatar file missing: $m" } }
        }
        if ($bMiss.Count -gt 0 -and (& $has $BlitzSave)) { foreach ($m in $bMiss) { Add-Result 'Bad' "Bad Update file missing: $m" } }
        if ($aMiss.Count -gt 0 -and $bMiss.Count -gt 0 -and -not $aProfile -and -not (& $has $BlitzSave)) { Add-Result 'Bad' 'No exploit entry point found in the Content folder.' }

        if (-not (& $has 'BadUpdatePayload/default.xex')) {
            Add-Result 'Bad' 'BadUpdatePayload/default.xex is missing, so nothing would run after the exploit.'
            if (& $has 'BadUpdatePayload/FreeMyXe.xex') { Add-Result 'Bad' 'FreeMyXe.xex is there but has to be renamed to default.xex.' }
        } else {
            $hash = Get-Sha256 (Join-Rel $Root 'BadUpdatePayload/default.xex')
            $id = $KnownXex[$hash]
            if (-not $id) { $m = Read-Manifest $Root; foreach ($k in 'XeUnshackle', 'FreeMyXe') { if ($m[$k] -and $m[$k].Files['BadUpdatePayload/default.xex'] -eq $hash) { $id = $m[$k].Name } } }
            if ($id -eq 'DEMO') { Add-Result 'Bad' 'default.xex is the demo that ships with Bad Update, not XeUnshackle or FreeMyXe.' }
            elseif ($id) { Add-Result 'Good' "Payload: $id" }
            else { Add-Result 'Warn' 'default.xex is present but is not a version this tool recognises.' }
            if ($id -like 'XeUnshackle*' -and -not (& $has 'launch.ini')) { Add-Result 'Warn' 'launch.ini is missing from the top level, so XeUnshackle has no DashLaunch settings.' }
        }
        if (& $has $XeXMenuFile) { Add-Result 'Good' 'XeXMenu found.' }
        if (& $has 'Aurora/Aurora.xex') { Add-Result 'Good' 'Aurora found.' }
        if (& $has 'Applications/DashLaunch/default.xex') { Add-Result 'Good' 'DashLaunch app found.' }
        if (& $has 'RB3DX') {
            if ((& $has 'RB3DX/default.xex') -and (& $has 'RB3DX/gen')) { Add-Result 'Good' 'Rock Band 3 Deluxe files found. They still have to be copied into the game on the console.' }
            else { Add-Result 'Warn' 'The RB3DX folder is incomplete. Build again with Rock Band 3 Deluxe ticked.' }
        }
        if (& $has '$SystemUpdate') { Add-Result 'Good' 'System update found.' }
        $out.ToArray()
    }

    # ---- The build -----------------------------------------------------------
    function Invoke-XbBuild {
        # Opt: Avatar, Blitz (bool), Payload, Extras (string[]), Folders, Format (bool), Drive, Root, Cache
        param($Sync, $Opt)
        $work = Join-Path ([IO.Path]::GetTempPath()) ('XbUsb_' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
        $stage = Join-Path $work 'stage'
        $skipped = @()
        try {
            New-Item -ItemType Directory -Path $stage, $Opt.Cache -Force | Out-Null

            # 1. Download and unpack. The payload comes after the exploit so its default.xex wins.
            Write-XbLog $Sync 'Step 1 of 3: getting the files' 'Head'
            $required = @()
            if ($Opt.Blitz)  { $required += 'Blitz' }
            if ($Opt.Avatar) { $required += 'Avatar' }
            $required += $Opt.Payload
            $extras = @($Opt.Extras)
            if ($extras -contains 'Aurora' -and -not $Opt.Format -and (Test-Path -LiteralPath (Join-Rel $Opt.Root 'Aurora/Aurora.xex'))) {
                Write-XbLog $Sync 'Aurora is already on the drive, leaving it and its settings alone.'
                $extras = @($extras | Where-Object { $_ -ne 'Aurora' })
            }
            $before = @{}
            if (-not $Opt.Format -and $Opt.Root) { $before = Read-Manifest $Opt.Root }
            $used = @{}; $owner = @{}; $online = $true
            foreach ($key in ($required + $extras)) {
                Assert-NotCancelled $Sync
                # Newest release first, then the tested version as a safety net.
                $choices = @($Packages[$key])
                if ($online -and $Packages[$key].Repo) {
                    $Sync.Status = "Looking for the newest $($Packages[$key].Title)..."
                    try {
                        $newest = Get-LatestPackage $key
                        if ($newest -and $newest.IsNew) {
                            $choices = @($newest) + $choices
                            Write-XbLog $Sync "$($Packages[$key].Title): the newest version is $($newest.Version)."
                        }
                    } catch { $online = $false; Write-XbLog $Sync 'Could not check GitHub for newer versions, so the tested versions are used.' 'Warn' }
                }
                if ($key -eq 'RB3DX' -and $choices[0].IsNew -and $before['RB3DX'] -and $choices[0].Sha256 -and $before['RB3DX'].Sha256 -eq $choices[0].Sha256) {
                    $gone = @($before['RB3DX'].Files.Keys | Where-Object { -not (Test-Path -LiteralPath (Join-Rel $Opt.Root $_)) })
                    if (-not $gone.Count) { Write-XbLog $Sync 'Rock Band 3 Deluxe on the drive is already the newest, leaving it.' 'Good'; continue }
                }
                for ($c = 0; $c -lt $choices.Count; $c++) {
                    $pkg = $choices[$c]
                    $dir = Join-Path $work "$key$c"
                    $part = Join-Path $work "stage_$key$c"
                    try {
                        New-Item -ItemType Directory -Path $part -Force | Out-Null
                        $reused = Test-Path -LiteralPath (Join-Path $Opt.Cache $pkg.File)
                        $archive = Get-Package $Sync $key $Opt.Cache $pkg
                        $Sync.Status = "Unpacking $($pkg.Name)..."
                        try { Expand-Package $archive $dir }
                        catch {
                            # A saved copy may be cut short. Fetch it once more, keeping the old one if that fails.
                            if (-not $reused -or $_.Exception.Message -like 'Install 7-Zip*') { throw }
                            Write-XbLog $Sync "$($pkg.Name): the saved copy would not unpack, downloading it again." 'Warn'
                            $why = $_
                            Move-Item -LiteralPath $archive -Destination "$archive.old" -Force
                            try { $archive = Get-Package $Sync $key $Opt.Cache $pkg }
                            catch { Move-Item -LiteralPath "$archive.old" -Destination $archive -Force; if ($Sync.Cancel) { throw }; throw $why }
                            Remove-Item -LiteralPath "$archive.old" -Force
                            if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
                            Expand-Package $archive $dir
                        }
                        Add-ToStage $key $dir $part
                        Remove-Item -LiteralPath $dir -Recurse -Force
                        # Does this version still have the files the console looks for?
                        $want = switch ($key) { 'Avatar' { $CommonFiles + $AvatarFiles } 'Blitz' { $CommonFiles + $BlitzFiles } { $_ -in 'XeUnshackle', 'FreeMyXe' } { 'BadUpdatePayload/default.xex' } default { } }
                        foreach ($n in $want) { if (-not (Test-Path -LiteralPath (Join-Rel $part $n))) { throw "its files are laid out differently ($n is missing)." } }
                        foreach ($d in Get-ChildItem -LiteralPath $part -Recurse -Directory -Force) { [void][IO.Directory]::CreateDirectory((Join-Rel $stage $d.FullName.Substring($part.Length))) }
                        foreach ($f in Get-ChildItem -LiteralPath $part -Recurse -File -Force) {
                            $rel = $f.FullName.Substring($part.Length).TrimStart('\', '/')
                            Move-Item -LiteralPath $f.FullName -Destination (Join-Rel $stage $rel) -Force
                            $owner[($rel -replace '\\', '/')] = $key
                        }
                        $sha = if ($pkg.Sha256) { $pkg.Sha256 } else { Get-Sha256 $archive }
                        $used[$key] = @{ Name = $pkg.Name; Version = "$($pkg.Version)"; Sha256 = $sha; Files = @{} }
                        Remove-OldDownloads $Sync $pkg $key $Opt.Cache
                        break
                    } catch {
                        if ($Sync.Cancel) { throw }
                        if ($c -lt $choices.Count - 1) {
                            Write-XbLog $Sync "$($pkg.Name) could not be used: $($_.Exception.Message) Using the tested version instead." 'Warn'
                            continue
                        }
                        if ($required -contains $key) { throw }
                        $skipped += $pkg.Name
                        Write-XbLog $Sync "$($pkg.Name) skipped: $($_.Exception.Message)" 'Warn'
                    }
                }
            }
            if ($Opt.Folders) { foreach ($n in 'Games', 'Emulators') { New-Item -ItemType Directory -Path (Join-Path $stage $n) -Force | Out-Null } }

            $need = @($CommonFiles + 'BadUpdatePayload/default.xex')
            if ($Opt.Avatar) { $need += $AvatarFiles }
            if ($Opt.Blitz)  { $need += $BlitzFiles }
            foreach ($n in $need) { if (-not (Test-Path -LiteralPath (Join-Rel $stage $n))) { throw "The prepared files are incomplete ($n is missing). The USB drive was not touched." } }

            # 2. Write to the drive. This is the first point where it changes.
            Assert-NotCancelled $Sync
            Write-XbLog $Sync 'Step 2 of 3: writing to the drive' 'Head'
            $root = $Opt.Root
            $files = @(Get-ChildItem -LiteralPath $stage -Recurse -File -Force)
            $bytes = ($files | Measure-Object Length -Sum).Sum
            if ($Opt.Format -and [Math]::Min($Opt.Drive.DiskSize, 32000MB) -lt $bytes + 50MB) { throw "The drive is too small: $(Format-Size $bytes) needed. Nothing was changed." }
            if ($Opt.Format) { $root = Format-XbDrive $Sync $Opt.Drive }
            elseif ($Opt.Drive) {
                Assert-SameDisk $Opt.Drive -CheckLetter
                if ((New-Object IO.DriveInfo($root)).DriveFormat -ne 'FAT32') { throw 'The drive is no longer FAT32. Nothing was changed.' }
            }

            if ($Opt.Drive -and -not $Opt.Format) {
                $free = (New-Object IO.DriveInfo($root)).AvailableFreeSpace
                foreach ($f in $files) {      # space that replaced files give back
                    $old = Join-Rel $root $f.FullName.Substring($stage.Length)
                    if (Test-Path -LiteralPath $old -PathType Leaf) { $free += (Get-Item -LiteralPath $old -Force).Length }
                }
                if ($free -lt $bytes + 5MB) { throw "Not enough free space: $(Format-Size $bytes) needed, $(Format-Size $free) available. Nothing was changed." }
            }

            # launch.ini is only edited later if it is ours: new, or identical to the shipped one.
            $ini = Join-Path $root 'launch.ini'
            $iniStaged = Join-Path $stage 'launch.ini'
            $iniOurs = (Test-Path -LiteralPath $iniStaged) -and (-not (Test-Path -LiteralPath $ini) -or (Get-Sha256 $ini) -eq (Get-Sha256 $iniStaged))

            $Sync.Touched = $true
            $xex = Join-Rel $root 'BadUpdatePayload/default.xex'
            if ((Test-Path -LiteralPath $xex) -and -not (Test-KnownXex $root $xex)) {
                $bak = "default.xex.$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
                Copy-Item -LiteralPath $xex -Destination (Join-Path (Split-Path $xex) $bak)
                Write-XbLog $Sync "Your existing default.xex is not one this tool knows, so it was saved as $bak." 'Warn'
            }

            foreach ($d in Get-ChildItem -LiteralPath $stage -Recurse -Directory -Force) {
                New-Item -ItemType Directory -Path (Join-Rel $root $d.FullName.Substring($stage.Length)) -Force | Out-Null
            }
            $copied = @(); $done = 0L
            foreach ($f in $files) {
                Assert-NotCancelled $Sync
                $rel = $f.FullName.Substring($stage.Length).TrimStart('\', '/')
                $to = Join-Rel $root $rel
                if ($KeepFiles -contains ($rel -replace '\\', '/') -and (Test-Path -LiteralPath $to)) {
                    Write-XbLog $Sync "Kept your existing $rel"
                } else {
                    $Sync.Status = "Copying $rel"
                    if ($f.Length -gt 16MB) { Copy-LargeFile $Sync $f.FullName $to $rel $done $bytes }
                    else { Copy-Item -LiteralPath $f.FullName -Destination $to -Force }
                    $copied += @{ From = $f.FullName; To = $to; Rel = $rel }
                }
                $done += $f.Length
                $Sync.Percent = [int](100 * $done / [Math]::Max(1, $bytes))
            }
            Write-XbLog $Sync "Copied $($copied.Count) files ($(Format-Size $bytes))."

            # Only now remove leftovers, so an interrupted copy never strips a working drive first.
            $staged = @($files | ForEach-Object { $_.Name })
            $old = @(Get-ChildItem -LiteralPath (Join-Path $root 'BadUpdatePayload') -File | Where-Object { $_.Name -like 'BadUpdateExploit*.bin' -and $staged -notcontains $_.Name })
            if ($old.Count) { $old | Remove-Item -Force; Write-XbLog $Sync "Removed $($old.Count) older exploit file(s)." }
            if (-not $Opt.Avatar) {
                $p = Join-Rel $root $AvatarProfileDir
                if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force; Write-XbLog $Sync 'Removed the ABadAvatar profile (not selected).' }
            }
            if (-not $Opt.Blitz) {
                $p = Join-Rel $root $BlitzSave
                if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force; Write-XbLog $Sync 'Removed the Rock Band Blitz exploit save (not selected).' }
            }

            # Files from earlier versions of what was just replaced: only ones the tool put
            # there itself, that are not part of the new set and were not changed since.
            $replaced = @($used.Keys)
            if ($Opt.Payload -eq 'FreeMyXe') { $replaced += 'XeUnshackle' } else { $replaced += 'FreeMyXe' }
            $gone = 0
            foreach ($k in $replaced) {
                if (-not $before[$k]) { continue }
                foreach ($rel in @($before[$k].Files.Keys)) {
                    if ($owner.ContainsKey($rel) -or $KeepFiles -contains $rel) { continue }
                    $path = Join-Rel $root $rel
                    if ((Test-Path -LiteralPath $path -PathType Leaf) -and (Get-Sha256 $path) -eq $before[$k].Files[$rel]) { Remove-Item -LiteralPath $path -Force; $gone++ }
                }
                $before.Remove($k)
            }
            if ($gone) { Write-XbLog $Sync "Removed $gone file(s) left over from older versions." }

            # 3. Read everything back.
            Write-XbLog $Sync 'Step 3 of 3: checking the drive' 'Head'
            $i = 0; $badCopies = @(); $cachedReads = 0
            foreach ($c in $copied) {
                Assert-NotCancelled $Sync
                $i++; $Sync.Percent = [int](100 * $i / $copied.Count); $Sync.Status = "Checking $($c.Rel)"
                try { $got = [XbUsb.RawRead]::Sha256($c.To) } catch { $cachedReads++; $got = Get-Sha256 $c.To }
                if ((Get-Sha256 $c.From) -ne $got) { $badCopies += $c.Rel }
                $rel = $c.Rel -replace '\\', '/'
                if ($owner[$rel] -and $used[$owner[$rel]]) { $used[$owner[$rel]].Files[$rel] = $got }
            }
            if ($badCopies.Count) { throw "These files did not copy correctly: $($badCopies -join ', '). The USB drive may be failing, so try another one." }
            if ($cachedReads) { Write-XbLog $Sync 'Every copied file matches, but some checks may have come from memory instead of the drive. For a stronger check, replug the drive and click Check drive.' 'Warn' }
            else { Write-XbLog $Sync 'Every copied file matches the original, read back from the drive itself.' 'Good' }

            if ($Opt.Payload -eq 'XeUnshackle' -and (Test-Path -LiteralPath $ini) -and (Test-Path -LiteralPath (Join-Rel $root 'Aurora/Aurora.xex'))) {
                if (-not $iniOurs) { Write-XbLog $Sync 'launch.ini is your own version, so it was not edited. For Aurora to start by itself it needs: Default = Usb:\Aurora\Aurora.xex' }
                elseif (Set-LaunchDefault $ini 'Usb:\Aurora\Aurora.xex') { Write-XbLog $Sync 'launch.ini: Aurora set to start automatically.' 'Good' }
            }

            foreach ($k in $used.Keys) { $before[$k] = $used[$k] }
            if (-not $Opt.Avatar) { $before.Remove('Avatar') }
            if (-not $Opt.Blitz) { $before.Remove('Blitz') }
            Write-Manifest $root $before

            $results = @(Test-XbLayout $root)
            foreach ($r in $results) { Write-XbLog $Sync $r.Text $r.Kind }
            if ($results | Where-Object { $_.Kind -eq 'Bad' }) { throw 'The finished drive did not pass the layout check. See the log.' }
            $Sync.Root = $root
            $Sync.Skipped = $skipped
            $Sync.Success = $true
        } catch {
            $Sync.Error = $_.Exception.Message
            if ($Sync.Touched) { $Sync.Error += ' The drive is incomplete. Build again before using it.' }
        } finally {
            if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }

    function Test-KnownXex {
        param([string]$Root, [string]$Path)
        $h = Get-Sha256 $Path
        if ($KnownXex.ContainsKey($h)) { return $true }
        $m = Read-Manifest $Root
        foreach ($k in 'XeUnshackle', 'FreeMyXe') { if ($m[$k] -and $m[$k].Files['BadUpdatePayload/default.xex'] -eq $h) { return $true } }
        $false
    }

    function Get-ConsoleSteps {
        param([bool]$Avatar, [bool]$Blitz, [string]$Payload, [bool]$SysUpdate, [bool]$Rb3)
        $s = @()
        $s += 'BEFORE YOU START'
        $s += '- The console must be on dashboard 2.0.17559.0 (Settings > System > Console Settings > System Info).'
        $s += '- Take it off the internet: unplug Ethernet or forget the Wi-Fi network. Running the exploit while online can get the console banned from Xbox Live.'
        $s += '- This is not permanent. The console goes back to stock at every power-off, and the exploit runs again next boot.'
        $s += ''
        if ($SysUpdate) {
            $s += 'SYSTEM UPDATE'
            $s += '1. Plug the USB drive in and accept the update prompt. Let it finish and reboot.'
            $s += '2. If avatars are still grey, run it once more. The avatar data can install as a separate pass.'
            $s += ''
        }
        if ($Avatar) {
            $s += 'ABADAVATAR'
            $s += '1. Avatars must look normal. Grey avatars mean the 17559 avatar data is missing: rebuild with "System update 17559" ticked.'
            $s += '2. Turn off auto sign-in: Guide > Settings > Profile > Sign-in Preferences.'
            $s += '3. Unplug the Kinect if you have one. It can lower the success rate.'
            $s += '4. Shut down, plug in the USB drive and power on. The exploit starts by itself at the profile screen, usually in about 2 seconds. Do not sign in to the ABadAvatar profile.'
            $s += '5. If it freezes, power off and try again. The author reports about 95% success.'
            $s += '- To skip the exploit on a boot, connect a controller and tap B repeatedly while the profile screen loads.'
            $s += ''
        }
        if ($Blitz) {
            $s += 'BAD UPDATE (ROCK BAND BLITZ)'
            if ($Avatar) { $s += '- With both on one drive, ABadAvatar runs at every boot. Skip it with B first if you want to use the game instead.' }
            $s += '1. You need Rock Band Blitz on the console. The trial works.'
            $s += '- If you have Rock Band DLC or custom songs, move them to another drive and leave it disconnected while the exploit runs.'
            $s += '2. Plug in the USB drive, start the game offline or signed out, and press A at "Press A To Start". Pick the USB drive if asked for storage.'
            $s += '3. Wait for the ring of light to go fully green. The Bad Update wiki allows up to 20 minutes. If it freezes, power off and try again.'
            $s += ''
        }
        $s += "ONCE $($Payload.ToUpperInvariant()) APPEARS"
        $s += '1. Write down or photograph the CPU key, and keep it private.'
        if ($Payload -eq 'FreeMyXe') { $s += '2. Accept the patch prompt. Homebrew such as XeXMenu then starts from the normal dashboard, and Aurora can be started from XeXMenu.' }
        else { $s += '2. Exit XeUnshackle. Aurora starts by itself if you included it. Leave the USB drive plugged in.'
            $s += '- Its launch.ini loads Xbdm and JRPC2, which let PCs on your network control the console. Clear plugin1 and plugin3 in launch.ini if you do not want that.' }
        $s += '3. Back up the NAND before anything else.'
        $s += '4. Never flash a modified NAND or run anything that writes to it. On a retail console that is a brick.'
        $s += '5. Go offline again before you power off, so the next boot starts disconnected.'
        if ($Rb3) {
            $s += ''
            $s += 'ROCK BAND 3 DELUXE (once Aurora is open)'
            $s += '- You need your own Rock Band 3 disc. The digital (Games on Demand) version is not supported. Back up your save first.'
            $s += '1. Put the disc in. In the Aurora file manager, copy everything on Dvd: into a new folder, Hdd1:\Games\Rock Band 3. It needs about 8 GB.'
            $s += '2. Add Hdd1:\Games as a game path in the Aurora settings, scan, and check that the normal game starts.'
            $s += '3. In that game folder, rename default.xex to default_vanilla.xex.'
            $s += '4. Open Usb0:\RB3DX, copy default.xex and gen, and paste them into the game folder. Say yes to replacing files.'
            $s += '5. In Aurora, press Y on Rock Band 3 and turn off its title updates. Deluxe has the last one built in.'
            $s += '- Songs missing? Delete only the "Rock Band 3 Song Cache" in the Xbox storage menu. The game rebuilds it.'
            $s += '- To undo it: delete the new default.xex and the patch_xbox files in gen, then rename default_vanilla.xex back.'
            $s += '- Do not change anything in Hdd1:\Content. Your songs and saves are there.'
        }
        $s -join "`r`n"
    }
}
. $Core

if ($LoadOnly) { return }

# ============================================================================
#  GUI
# ============================================================================
if ($PSVersionTable.PSVersion.Major -ge 6 -and -not $IsWindows) { throw 'This tool needs Windows.' }
$ScriptFile = $PSCommandPath

function Test-Admin {
    (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Start-Hidden {
    # Starts this script again with no console window. The tool's own window still shows.
    param([switch]$OpenGuide, [switch]$Elevated)
    $exe = Join-Path $PSHOME $(if ($PSVersionTable.PSVersion.Major -ge 6) { 'pwsh.exe' } else { 'powershell.exe' })
    $path = $ScriptFile
    if ($Elevated) {
        # An elevated window does not see mapped drives, so use the network path.
        $map = (Get-Item -LiteralPath $path).PSDrive
        if ($map -and "$($map.DisplayRoot)" -like '\\*') { $path = "$($map.DisplayRoot)".TrimEnd('\') + $path.Substring(2) }
    }
    $line = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$path`" -NoConsole"
    if ($OpenGuide) { $line += ' -Guide' }
    $start = @{ FilePath = $exe; ArgumentList = $line; WindowStyle = 'Hidden' }
    if ($Elevated) { $start.Verb = 'RunAs' }
    Start-Process @start
}

# Always hand over to an administrator copy without a console. -NoConsole marks that copy,
# so it never tries again, even on a PC where Windows does not raise the rights.
if (-not $NoConsole -and $ScriptFile) {
    try { Start-Hidden -OpenGuide:$Guide -Elevated:(-not (Test-Admin)); return }
    catch {
        Add-Type -AssemblyName System.Windows.Forms
        [void][Windows.Forms.MessageBox]::Show("This tool needs administrator rights and did not get them, so it will close.`r`n`r`nStart it again and choose Yes when Windows asks.`r`n`r`n$($_.Exception.GetBaseException().Message)", "$AppName v$AppVersion", 'OK', 'Warning')
        return
    }
}

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
# With no console, a startup error would otherwise vanish without a trace.
trap {
    [void][Windows.Forms.MessageBox]::Show("The tool could not continue:`r`n`r`n$($_.Exception.Message)`r`n`r`n$($_.InvocationInfo.PositionMessage)", "$AppName v$AppVersion", 'OK', 'Error')
    break
}
[Windows.Forms.Application]::EnableVisualStyles()

# Give the taskbar its own entry and icon instead of PowerShell's.
try {
    Add-Type -Namespace XbUsb -Name Shell -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, IntPtr l);
[DllImport("user32.dll", EntryPoint = "SetClassLongPtrW")] public static extern IntPtr SetClassLongPtr(IntPtr h, int index, IntPtr value);
'@
    [void][XbUsb.Shell]::SetCurrentProcessExplicitAppUserModelID('BadUpdateUsbBuilder.Desktop')
} catch { Write-Verbose "Taskbar id not set: $_" }

$CacheDir = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'BadUpdateUsbBuilder\Downloads'
# Earlier versions were called Xbox 360 USB Builder. Bring their downloads along.
$oldData = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Xbox360UsbBuilder'
$newData = Split-Path $CacheDir
if ((Test-Path -LiteralPath $oldData) -and -not (Test-Path -LiteralPath $newData)) {
    try { Move-Item -LiteralPath $oldData -Destination $newData } catch { Write-Verbose "Old downloads not moved: $_" }
}
$FolderText = 'A folder on this PC (copy to a USB drive later)...'

function New-Color { param([string]$Hex) [Drawing.ColorTranslator]::FromHtml($Hex) }
$C = @{
    Back = New-Color '#1B1E1C'; Panel = New-Color '#262B28'; Field = New-Color '#121513'; Line = New-Color '#3B433E'
    Text = New-Color '#ECF1ED'; Dim = New-Color '#A3AFA7'; Green = New-Color '#8CD13F'; GreenDark = New-Color '#4B7F16'
    Amber = New-Color '#F2BE4B'; Red = New-Color '#FF8A7A'
}
$FontUi   = New-Object Drawing.Font('Segoe UI', 9)
$FontHead = New-Object Drawing.Font('Segoe UI Semibold', 9.5)

# --- Artwork (original, drawn for this tool)
$IconData = @'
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
'@
$HeaderData = @'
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
'@
$IconFile = Join-Path (Split-Path $CacheDir) 'BadUpdateUsbBuilder.ico'

function New-AppIcon {
    New-Object Drawing.Icon((New-Object IO.MemoryStream(, [Convert]::FromBase64String($IconData))))
}

function Set-TaskbarIcon {
    # Also puts the icon on the window class. Without it the taskbar can fall back to a blank
    # program picture, because Explorer cannot always ask an administrator window for its icon.
    param([IntPtr]$Handle)
    try {
        $script:BigIcon = New-Object Drawing.Icon($AppIcon, [Windows.Forms.SystemInformation]::IconSize)
        $script:SmallIcon = New-Object Drawing.Icon($AppIcon, [Windows.Forms.SystemInformation]::SmallIconSize)
        [void][XbUsb.Shell]::SendMessage($Handle, 0x80, [IntPtr]1, $script:BigIcon.Handle)      # WM_SETICON
        [void][XbUsb.Shell]::SendMessage($Handle, 0x80, [IntPtr]0, $script:SmallIcon.Handle)
        [void][XbUsb.Shell]::SetClassLongPtr($Handle, -14, $script:BigIcon.Handle)              # GCLP_HICON
        [void][XbUsb.Shell]::SetClassLongPtr($Handle, -34, $script:SmallIcon.Handle)            # GCLP_HICONSM
    } catch { Write-Verbose "Taskbar icon not set: $_" }
}

function New-DesktopShortcut {
    if (-not $ScriptFile) { [void](Show-Message 'Save this script as a file first.'); return }
    try {
        [void][IO.Directory]::CreateDirectory((Split-Path $IconFile))
        [IO.File]::WriteAllBytes($IconFile, [Convert]::FromBase64String($IconData))
        $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) "$AppName.lnk"))
        $lnk.TargetPath = Join-Path $PSHOME $(if ($PSVersionTable.PSVersion.Major -ge 6) { 'pwsh.exe' } else { 'powershell.exe' })
        $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptFile`""
        $lnk.WorkingDirectory = Split-Path $ScriptFile
        $lnk.IconLocation = "$IconFile,0"
        $lnk.WindowStyle = 7
        $lnk.Description = 'Prepare a USB drive for Xbox 360 homebrew'
        $lnk.Save()
        $lblStatus.Text = 'Shortcut added to your desktop. Keep the script where it is, because the shortcut points to it.'
    } catch { Add-LogLine "Could not create the shortcut: $($_.Exception.Message)" 'Bad' }
}

function Add-Control {
    param($Parent, [string]$Type, [int]$X, [int]$Y, [int]$W, [int]$H, [string]$Text = '', [hashtable]$Set = @{})
    $ctl = New-Object "Windows.Forms.$Type"
    $ctl.SetBounds($X, $Y, $W, $H)
    if ($Text) { $ctl.Text = $Text }
    $ctl.ForeColor = $C.Text
    foreach ($k in $Set.Keys) { $ctl.$k = $Set[$k] }
    $Parent.Controls.Add($ctl)
    $ctl
}

function Add-Button {
    param($Parent, [int]$X, [int]$Y, [int]$W, [string]$Text, [switch]$Primary)
    $b = Add-Control $Parent 'Button' $X $Y $W 30 $Text @{ FlatStyle = 'Flat'; BackColor = $C.Panel }
    $b.FlatAppearance.BorderColor = $C.Line
    if ($Primary) { $b.BackColor = $C.GreenDark; $b.FlatAppearance.BorderColor = $C.Green; $b.Font = $FontHead }
    $b
}

function Add-Section {
    param([string]$Title, [int]$Y, [int]$H, [int]$X = 12, [int]$W = 616)
    $p = Add-Control $form 'Panel' $X $Y $W $H '' @{ BackColor = $C.Panel }
    [void](Add-Control $p 'Label' 10 7 ($W - 20) 20 $Title @{ Font = $FontHead; ForeColor = $C.Green })
    $p
}

function Initialize-Scaling {
    # Sizes below are for 96 dpi. This scales them when the host is DPI-aware.
    param($Target)
    $Target.SuspendLayout()
    $Target.AutoScaleDimensions = New-Object Drawing.SizeF(96, 96)
    $Target.AutoScaleMode = 'Dpi'
}

$form = New-Object Windows.Forms.Form
Initialize-Scaling $form
$form.Text = "$AppName v$AppVersion"
$form.ClientSize = New-Object Drawing.Size(640, 664)
$form.FormBorderStyle = 'FixedSingle'; $form.MaximizeBox = $false
$form.StartPosition = 'CenterScreen'
$form.BackColor = $C.Back; $form.ForeColor = $C.Text; $form.Font = $FontUi
$AppIcon = New-AppIcon
$form.Icon = $AppIcon
$tip = New-Object Windows.Forms.ToolTip
$tip.AutoPopDelay = 20000

# --- Header
$pHead = Add-Control $form 'Panel' 0 0 640 56 '' @{ BackColor = $C.Panel; BackgroundImageLayout = 'Stretch' }
try { $pHead.BackgroundImage = [Drawing.Image]::FromStream((New-Object IO.MemoryStream(, [Convert]::FromBase64String($HeaderData)))) } catch { Write-Verbose "Header art not loaded: $_" }
$clear = [Drawing.Color]::Transparent
[void](Add-Control $pHead 'Label' 68 7 380 24 $AppName @{ BackColor = $clear; Font = (New-Object Drawing.Font('Segoe UI Semibold', 13)) })
[void](Add-Control $pHead 'Label' 69 31 380 18 "Xbox 360 homebrew USB setup, version $AppVersion" @{ BackColor = $clear; ForeColor = (New-Color '#B9D3C6') })
$btnShortcut = Add-Button $pHead 494 13 134 'Desktop shortcut'
$tip.SetToolTip($btnShortcut, 'Puts an icon on your desktop that opens this tool without a terminal window.')

# --- 1. USB drive
$pDrive = Add-Section '1. USB drive' 68 112
$cboDrive = Add-Control $pDrive 'ComboBox' 12 31 502 24 '' @{ DropDownStyle = 'DropDownList'; BackColor = $C.Field; FlatStyle = 'Flat' }
$btnRefresh = Add-Button $pDrive 522 28 82 'Refresh'
$chkFormat = Add-Control $pDrive 'CheckBox' 12 61 300 22 'Erase the drive and format it as FAT32 first'
$lblDrive = Add-Control $pDrive 'Label' 12 85 592 20 '' @{ ForeColor = $C.Dim }

# --- 2. Exploit / 3. Payload
$pExploit = Add-Section '2. How the exploit starts' 188 108 12 304
$rdoAvatar = Add-Control $pExploit 'RadioButton' 12 30 286 22 'ABadAvatar 1.3: at boot, no game needed' @{ Checked = $true }
$rdoBlitz  = Add-Control $pExploit 'RadioButton' 12 53 286 22 'Bad Update 1.3: from Rock Band Blitz'
$rdoBoth   = Add-Control $pExploit 'RadioButton' 12 76 286 22 'Both on the same drive'

$pPayload = Add-Section '3. What runs afterwards' 188 108 324 304
$rdoXeU = Add-Control $pPayload 'RadioButton' 12 30 286 22 'XeUnshackle 1.03: plugins, starts Aurora' @{ Checked = $true }
$rdoFmx = Add-Control $pPayload 'RadioButton' 12 53 286 22 'FreeMyXe 1.2.1: simpler, no DashLaunch'

# --- 4. Extras
$pExtra = Add-Section '4. Extras' 304 104
$chkXex  = Add-Control $pExtra 'CheckBox' 12 30 190 22 'XeXMenu 1.1 (file manager)' @{ Checked = $true }
$chkAur  = Add-Control $pExtra 'CheckBox' 214 30 190 22 'Aurora 0.7b.2 (dashboard)' @{ Checked = $true }
$chkDl   = Add-Control $pExtra 'CheckBox' 416 30 190 22 'DashLaunch settings app'
$chkSys  = Add-Control $pExtra 'CheckBox' 12 53 190 22 'System update 17559'
$chkRb3  = Add-Control $pExtra 'CheckBox' 214 53 190 22 'Rock Band 3 Deluxe (mod)'
$chkDirs = Add-Control $pExtra 'CheckBox' 416 53 190 22 'Games, Emulators folders'
[void](Add-Control $pExtra 'Label' 12 78 592 20 'Tick the system update if the console is not on 17559, or if its avatars show as grey.' @{ ForeColor = $C.Dim })

# --- Log, progress, buttons
$log = Add-Control $form 'RichTextBox' 12 416 616 160 '' @{ BackColor = $C.Field; BorderStyle = 'None'; ReadOnly = $true; DetectUrls = $false; ScrollBars = 'Vertical'; Font = (New-Object Drawing.Font('Consolas', 9)) }
$lblStatus = Add-Control $form 'Label' 12 582 616 18 'Ready.' @{ ForeColor = $C.Dim; AutoEllipsis = $true }
$bar = Add-Control $form 'ProgressBar' 12 603 616 8
$btnBuild = Add-Button $form 12 621 116 'Build USB' -Primary
$btnGuide = Add-Button $form 136 621 92 'Guide me'
$btnCheck = Add-Button $form 236 621 92 'Check drive'
$btnSteps = Add-Button $form 336 621 92 'Xbox steps'
$btnCache = Add-Button $form 436 621 92 'Downloads'
$btnEject = Add-Button $form 536 621 92 'Eject'

$tip.SetToolTip($btnGuide, 'Walks you through the setup one question at a time, then builds the drive.')
$tip.SetToolTip($btnSteps, 'What to do on the console once the drive is ready.')
$tip.SetToolTip($btnCheck, 'Looks at a drive that is already set up and reports anything missing, misplaced or out of date. It asks before it updates anything.')
$tip.SetToolTip($btnCache, 'Opens the folder where downloads are kept. You can also drop files here if a site blocks the download.')
$tip.SetToolTip($chkAur, 'With XeUnshackle, Aurora is also set to start automatically.')
$tip.SetToolTip($chkRb3, 'Adds the free mod (a 411 MB download) in its own RB3DX folder. You need your own Rock Band 3 disc. The steps are shown after the build.')
$tip.SetToolTip($chkFormat, 'Needs administrator rights. Drives over 32 GB get one 32 GB partition, because that is the Windows limit for FAT32.')

function Add-LogLine {
    param([string]$Text, [string]$Kind = 'Info')
    $color = switch ($Kind) { 'Good' { $C.Green } 'Warn' { $C.Amber } 'Bad' { $C.Red } 'Head' { $C.Text } default { $C.Dim } }
    $mark = switch ($Kind) { 'Good' { '  OK    ' } 'Warn' { '  NOTE  ' } 'Bad' { '  ERROR ' } 'Head' { '' } default { '        ' } }
    $log.SelectionStart = $log.TextLength
    $log.SelectionColor = $color
    $log.AppendText("$mark$Text`r`n")
    $log.ScrollToCaret()
}

function Show-Message {
    param([string]$Text, [string]$Icon = 'Information', [string]$Buttons = 'OK', [string]$Default = 'Button1')
    [Windows.Forms.MessageBox]::Show($form, $Text, $AppName, $Buttons, $Icon, $Default)
}

function Restart-AsAdmin {
    # True when an elevated copy has started and this one should close.
    param([switch]$OpenGuide)
    if (-not $ScriptFile) { [void](Show-Message 'Formatting needs administrator rights. Save this script as a file and run it from an administrator PowerShell window.'); return $false }
    if ((Show-Message 'Formatting needs administrator rights. Restart this tool as administrator?' 'Question' 'YesNo') -ne 'Yes') { return $false }
    try {
        Start-Hidden -OpenGuide:$OpenGuide -Elevated
        return $true
    } catch { Add-LogLine 'The restart was cancelled, so formatting stays off.' 'Warn'; return $false }
}

$script:Drives = @()
$script:Folder = ''
$script:Job = $null

function Get-SelectedDrive {
    $i = $cboDrive.SelectedIndex
    if ($i -ge 0 -and $i -lt $script:Drives.Count) { $script:Drives[$i] }
}
function Test-FolderSelected { $cboDrive.SelectedIndex -ge 0 -and $cboDrive.SelectedIndex -eq $script:Drives.Count }

function Update-DriveInfo {
    $d = Get-SelectedDrive
    $lblDrive.ForeColor = $C.Dim
    $chkFormat.Enabled = [bool]$d -and -not $script:Job
    if (-not $d) {
        $chkFormat.Checked = $false
        if (Test-FolderSelected) { $lblDrive.Text = if ($script:Folder) { $script:Folder } else { 'You choose the folder when you build.' } }
        else { $lblDrive.Text = 'Plug in a USB drive and click Refresh.' }
        return
    }
    if ($chkFormat.Checked) {
        $lblDrive.ForeColor = $C.Red
        $lblDrive.Text = "Everything on this $(Format-Size $d.DiskSize) drive will be erased."
        if ($d.DiskSize -gt 32000MB) { $lblDrive.Text += ' It will hold one 32 GB partition.' }
    } elseif (-not $d.FileSystem) {
        $lblDrive.ForeColor = $C.Amber
        $lblDrive.Text = 'Windows cannot read this drive as it is. It may still hold data, so check before erasing it.'
    } elseif ($d.FileSystem -ne 'FAT32') {
        $lblDrive.ForeColor = $C.Amber
        $lblDrive.Text = 'This drive is not FAT32, so the exploit cannot read it. Erasing it will fix that.'
    } elseif ($d.Style -ne 'MBR') {
        $lblDrive.ForeColor = $C.Amber
        $lblDrive.Text = "FAT32, but the partition table is $($d.Style). ABadAvatar asks for MBR, so formatting is safer."
    } else { $lblDrive.Text = "FAT32 / MBR, $(Format-Size $d.Free) free. Your other files on it will be left alone." }
}

function Update-DriveList {
    param([string]$PreferLetter)
    $before = Get-SelectedDrive
    $wasFolder = Test-FolderSelected
    try { $script:Drives = @(Get-XbUsbDrive) }
    catch { $script:Drives = @(); Add-LogLine "Could not list USB drives: $($_.Exception.Message)" 'Bad' }
    $chkFormat.Checked = $false      # never carry an erase tick over to another drive
    $cboDrive.Items.Clear()
    foreach ($d in $script:Drives) { [void]$cboDrive.Items.Add($d.Display) }
    [void]$cboDrive.Items.Add($FolderText)
    $pick = -1
    for ($i = 0; $i -lt $script:Drives.Count; $i++) {
        if ($before -and $script:Drives[$i].UniqueId -eq $before.UniqueId -and $script:Drives[$i].Letter -eq $before.Letter) { $pick = $i }
    }
    if ($pick -lt 0 -and $before) {      # same disk, new letter (for example after formatting)
        for ($i = 0; $i -lt $script:Drives.Count; $i++) {
            if ($script:Drives[$i].UniqueId -eq $before.UniqueId -and $script:Drives[$i].DiskNumber -eq $before.DiskNumber -and $script:Drives[$i].Letter -eq $PreferLetter) { $pick = $i }
        }
    }
    if ($wasFolder) { $pick = $script:Drives.Count }
    elseif ($pick -lt 0 -and -not $before -and $script:Drives.Count -eq 1) { $pick = 0 }
    $cboDrive.SelectedIndex = $pick
    Update-DriveInfo
}

function Select-TargetFolder {
    $dlg = New-Object Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Choose the folder that stands in for the top level of the USB drive'
    if ($script:Folder) { $dlg.SelectedPath = $script:Folder }
    if ($dlg.ShowDialog($form) -ne 'OK') { return $false }
    $script:Folder = $dlg.SelectedPath
    Update-DriveInfo
    $true
}

function Confirm-Erase {
    # Typed confirmation, because external backup disks also show up as USB drives.
    param($Drive)
    # Ask Windows again now, and show every partition, including ones without a letter.
    $lines = @()
    try {
        Assert-SameDisk $Drive
        $parts = @(Get-Partition -DiskNumber $Drive.DiskNumber -ErrorAction SilentlyContinue)
        foreach ($p in $parts) {
            $v = $p | Get-Volume -ErrorAction SilentlyContinue | Select-Object -First 1
            $name = if ("$($p.DriveLetter)" -match '[A-Za-z]') { "$($p.DriveLetter):" } else { 'no letter' }
            $what = if ($v -and $v.FileSystem) { "$($v.FileSystem) $($v.FileSystemLabel)".Trim() } else { 'unreadable or locked' }
            $lines += "  $name  $(Format-Size $p.Size)  $what"
        }
    } catch { [void](Show-Message $_.Exception.Message 'Warning'); return $false }
    if ($lines.Count -gt 5) { $lines = @($lines[0..3]) + "  and $($lines.Count - 4) more" }
    if (-not $lines.Count) { $lines = @('  Windows lists no partitions. That does not prove it is empty.') }
    $f = New-Object Windows.Forms.Form
    Initialize-Scaling $f
    $f.Text = 'Erase this drive?'; $f.ClientSize = New-Object Drawing.Size(420, 300)
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.StartPosition = 'CenterParent'
    $f.BackColor = $C.Back; $f.ForeColor = $C.Text; $f.Font = $FontUi; $f.ShowInTaskbar = $false
    [void](Add-Control $f 'Label' 16 14 388 196 ("Everything on this disk will be permanently erased:`r`n`r`nDisk $($Drive.DiskNumber): $($Drive.Model), $(Format-Size $Drive.DiskSize)`r`n$($lines -join "`r`n")`r`n`r`nIf XeUnshackle has run from this drive, copy its BadUpdatePayload folder off first. It holds the backup of your console's MAC address."))
    [void](Add-Control $f 'Label' 16 219 170 20 'Type ERASE to continue:')
    $txt = Add-Control $f 'TextBox' 190 216 214 24 '' @{ BackColor = $C.Field; BorderStyle = 'FixedSingle' }
    $no = Add-Button $f 196 256 100 'Cancel'; $no.DialogResult = 'Cancel'
    $yes = Add-Button $f 304 256 100 'Erase'; $yes.DialogResult = 'OK'; $yes.Enabled = $false
    $txt.Add_TextChanged({ $yes.Enabled = $txt.Text.Trim() -ceq 'ERASE' }.GetNewClosure())
    $f.AcceptButton = $yes; $f.CancelButton = $no
    $f.ResumeLayout($false); $f.PerformLayout()
    $ok = $f.ShowDialog($form) -eq 'OK'
    $f.Dispose()
    $ok
}

function Show-Steps {
    $f = New-Object Windows.Forms.Form
    Initialize-Scaling $f
    $f.Text = 'On the console'; $f.ClientSize = New-Object Drawing.Size(600, 560); $f.StartPosition = 'CenterParent'
    $f.BackColor = $C.Back; $f.ForeColor = $C.Text; $f.Font = $FontUi; $f.Icon = $form.Icon; $f.ShowInTaskbar = $false
    $t = Add-Control $f 'TextBox' 12 12 576 496 '' @{ Multiline = $true; ReadOnly = $true; ScrollBars = 'Vertical'; BackColor = $C.Field; BorderStyle = 'None'; Anchor = 'Top,Bottom,Left,Right' }
    $steps = Get-ConsoleSteps -Avatar (-not $rdoBlitz.Checked) -Blitz (-not $rdoAvatar.Checked) -Payload $(if ($rdoFmx.Checked) { 'FreeMyXe' } else { 'XeUnshackle' }) -SysUpdate $chkSys.Checked -Rb3 $chkRb3.Checked
    $t.SetBounds(12, 12, 576, 496)      # again, now that it is multiline
    $t.Text = $steps
    $copy = Add-Button $f 368 518 106 'Copy text'; $copy.Anchor = 'Bottom,Right'
    $copy.Add_Click({ [Windows.Forms.Clipboard]::SetText($steps) }.GetNewClosure())
    $close = Add-Button $f 482 518 106 'Close'; $close.Anchor = 'Bottom,Right'; $close.DialogResult = 'Cancel'
    $f.CancelButton = $close; $f.ActiveControl = $close
    $f.ResumeLayout($false); $f.PerformLayout()
    [void]$f.ShowDialog($form)
    $f.Dispose()
}

# --- Guided setup: asks the questions one page at a time, fills in the main window, then builds.
function Update-GuideDrives {
    Update-DriveList
    $w = $script:Wz
    $w.Drive.Items.Clear()
    foreach ($d in $script:Drives) { [void]$w.Drive.Items.Add($d.Display) }
    $w.Drive.SelectedIndex = if ($script:Drives.Count -eq 1) { 0 } else { -1 }
    Update-GuideDriveInfo
}

function Get-GuideDrive {
    $i = $script:Wz.Drive.SelectedIndex
    if ($i -ge 0 -and $i -lt $script:Drives.Count) { $script:Drives[$i] }
}

function Update-GuideDriveInfo {
    $w = $script:Wz
    $d = Get-GuideDrive
    $w.Info.ForeColor = $C.Dim
    if (-not $d) {
        $w.Info.Text = if ($script:Drives.Count) { 'Choose your USB stick from the list. Check the size and name.' } else { 'No USB drive found. Plug one in and click Refresh.' }
    } elseif ($w.Erase.Checked) {
        $w.Info.ForeColor = $C.Red
        $w.Info.Text = "Everything on this $(Format-Size $d.DiskSize) drive will be erased. You will be asked to confirm before it happens."
        if ($d.DiskSize -gt 32000MB) { $w.Info.Text += ' It will hold one 32 GB partition.' }
    } elseif (-not $d.FileSystem) {
        $w.Info.ForeColor = $C.Amber
        $w.Info.Text = 'Windows cannot read this drive. It may still hold data. To use it, it has to be erased.'
    } elseif ($d.FileSystem -ne 'FAT32') {
        $w.Info.ForeColor = $C.Amber
        $w.Info.Text = "This drive is $($d.FileSystem), but the Xbox exploit needs FAT32. To use it, it has to be erased."
    } else { $w.Info.Text = "This drive is ready to use as it is, with $(Format-Size $d.Free) free." }
}

function Get-GuideChoice {
    $w = $script:Wz
    @{
        Method = $(if ($w.Blitz.Checked) { 'Blitz' } else { 'Avatar' })
        Update = -not $w.AvOk.Checked
        Payload = $(if ($w.Fmx.Checked) { 'FreeMyXe' } else { 'XeUnshackle' })
        Aurora = $w.Aurora.Checked; XeXMenu = $w.Xex.Checked; Rb3 = $w.Rb3.Checked; Erase = $w.Erase.Checked
    }
}

function Set-GuidePage {
    param([int]$Number)
    $w = $script:Wz
    $w.Page = $Number
    for ($i = 0; $i -lt $w.Pages.Count; $i++) { $w.Pages[$i].Visible = ($i -eq $Number) }
    $w.Title.Text = $w.Titles[$Number]
    $w.Count.Text = "Step $($Number + 1) of $($w.Pages.Count)"
    $w.Back.Enabled = $Number -gt 0
    $w.Next.Text = if ($Number -eq $w.Pages.Count - 1) { 'Build USB' } else { 'Next' }
    if ($Number -eq $w.Pages.Count - 1) {
        $d = Get-GuideDrive; $g = Get-GuideChoice
        $extras = @(); if ($g.XeXMenu) { $extras += 'XeXMenu' }; if ($g.Aurora) { $extras += 'Aurora' }; if ($g.Update) { $extras += 'System update 17559' }; if ($g.Rb3) { $extras += 'Rock Band 3 Deluxe' }
        $w.Summary.Text = @(
            "USB drive:   $($d.Display)"
            "Files on it:   $(if ($g.Erase) { 'ERASED, then formatted as FAT32' } else { 'kept, new files are added' })"
            "Exploit:   $(if ($g.Method -eq 'Blitz') { 'Bad Update 1.3, started from Rock Band Blitz' } else { 'ABadAvatar 1.3, starts by itself at boot' })"
            "Runs next:   $($g.Payload)"
            "Extras:   $(if ($extras.Count) { $extras -join ', ' } else { 'none' })"
        ) -join "`r`n`r`n"
    }
}

function Step-Guide {
    $w = $script:Wz
    if ($w.Page -eq 1) {
        $d = Get-GuideDrive
        if (-not $d) { [void](Show-Message 'Choose a USB drive first.'); return }
        if (-not $w.Erase.Checked -and $d.FileSystem -ne 'FAT32') {
            [void](Show-Message 'The exploit only works from a FAT32 drive. Choose "Erase it", or use a different USB stick.' 'Warning'); return
        }
        if ($w.Erase.Checked -and -not (Test-Admin)) {
            if (Restart-AsAdmin -OpenGuide) { $w.Result = 'Restart'; $w.Form.Close() }
            return
        }
    }
    if ($w.Page -lt $w.Pages.Count - 1) { Set-GuidePage ($w.Page + 1); return }
    $w.Result = 'Build'
    $w.Form.Close()
}

function Show-Guide {
    $f = New-Object Windows.Forms.Form
    Initialize-Scaling $f
    $f.Text = 'Guided setup'; $f.ClientSize = New-Object Drawing.Size(560, 420)
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.StartPosition = 'CenterParent'
    $f.BackColor = $C.Back; $f.ForeColor = $C.Text; $f.Font = $FontUi; $f.Icon = $form.Icon; $f.ShowInTaskbar = $false
    $w = @{ Form = $f; Page = 0; Result = ''; Titles = 'Before you start', 'Choose your USB drive', 'Your Xbox', 'What to put on the drive', 'Check and build' }
    $script:Wz = $w
    $w.Title = Add-Control $f 'Label' 16 14 400 24 '' @{ Font = $FontHead; ForeColor = $C.Green }
    $w.Count = Add-Control $f 'Label' 440 14 104 20 '' @{ ForeColor = $C.Dim; TextAlign = 'TopRight' }
    $w.Pages = @(foreach ($n in 0..4) { Add-Control $f 'Panel' 16 44 528 318 '' @{ BackColor = $C.Panel } })
    $dim = @{ ForeColor = $C.Dim }

    $p = $w.Pages[0]
    [void](Add-Control $p 'Label' 14 14 500 290 (@(
        'This sets up a USB stick that lets your Xbox 360 run homebrew. It downloads the files, puts them in the right folders and checks them.'
        'You need:'
        "-  A USB stick, ideally an empty one.`r`n-  An internet connection on this PC.`r`n-  An Xbox 360 with a hard drive or built-in storage."
        'Good to know:'
        "-  This tool never touches the Xbox's own hard drive.`r`n-  Back up game saves you care about first, to a different USB stick. Homebrew apps you run later can change or delete files.`r`n-  The exploit is not permanent. It runs again each time you turn the console on.`r`n-  Keep the Xbox off the internet whenever the exploit runs, or it can be banned from Xbox Live."
    ) -join "`r`n`r`n"))

    $p = $w.Pages[1]
    [void](Add-Control $p 'Label' 14 14 500 36 'Plug in the stick. Unplug any backup drives so you cannot pick the wrong one.')
    $w.Drive = Add-Control $p 'ComboBox' 14 56 404 24 '' @{ DropDownStyle = 'DropDownList'; BackColor = $C.Field; FlatStyle = 'Flat' }
    $refresh = Add-Button $p 426 53 88 'Refresh'
    [void](Add-Control $p 'Label' 14 102 500 20 'What should happen to the files already on it?')
    $w.Keep = Add-Control $p 'RadioButton' 14 126 500 22 'Keep them and add the new files' @{ Checked = $true }
    $w.Erase = Add-Control $p 'RadioButton' 14 150 500 22 'Erase it and format it as FAT32'
    $w.Info = Add-Control $p 'Label' 14 190 500 60 '' $dim

    $p = $w.Pages[2]
    [void](Add-Control $p 'Label' 14 14 500 20 'Do the avatars on your Xbox look normal, and is it on version 2.0.17559.0?')
    [void](Add-Control $p 'Label' 14 34 500 20 'Version: Settings > System > Console Settings > System Info.' $dim)
    $q = Add-Control $p 'Panel' 14 56 500 74 '' @{ BackColor = $C.Panel }
    $w.AvOk  = Add-Control $q 'RadioButton' 0 0 500 22 'Yes, both'
    $w.AvBad = Add-Control $q 'RadioButton' 0 24 500 22 'No, avatars are grey or the version is older'
    $w.AvAsk = Add-Control $q 'RadioButton' 0 48 500 22 "I'm not sure (adds the official update to the stick, to be safe)" @{ Checked = $true }
    [void](Add-Control $p 'Label' 14 150 500 20 'How should the exploit start?')
    $q = Add-Control $p 'Panel' 14 172 500 50 '' @{ BackColor = $C.Panel }
    $w.Avatar = Add-Control $q 'RadioButton' 0 0 500 22 'By itself when the Xbox turns on (ABadAvatar, recommended)' @{ Checked = $true }
    $w.Blitz  = Add-Control $q 'RadioButton' 0 24 500 22 'From the game Rock Band Blitz, which must be on the console'
    [void](Add-Control $p 'Label' 14 234 500 56 'Have Rock Band songs on the Xbox? Choose ABadAvatar and leave the songs where they are. The Rock Band Blitz method asks you to move them to another drive first.' $dim)

    $p = $w.Pages[3]
    [void](Add-Control $p 'Label' 14 14 500 20 'What should run after the exploit?')
    $q = Add-Control $p 'Panel' 14 36 500 50 '' @{ BackColor = $C.Panel }
    $w.Xeu = Add-Control $q 'RadioButton' 0 0 500 22 'XeUnshackle: supports plugins and can open Aurora for you (recommended)' @{ Checked = $true }
    $w.Fmx = Add-Control $q 'RadioButton' 0 24 500 22 'FreeMyXe: simpler, returns you to the normal Xbox dashboard'
    [void](Add-Control $p 'Label' 14 106 500 20 'Which apps do you want?')
    $w.Aurora = Add-Control $p 'CheckBox' 14 128 500 22 'Aurora: a dashboard for launching games and apps' @{ Checked = $true }
    $w.Xex = Add-Control $p 'CheckBox' 14 152 500 22 'XeXMenu: a simple file manager' @{ Checked = $true }
    $w.Rb3 = Add-Control $p 'CheckBox' 14 176 500 22 'Rock Band 3 Deluxe: free mod for your own Rock Band 3 disc'
    [void](Add-Control $p 'Label' 14 206 500 56 'The mod does not include the game and does not support the digital version. The install steps are shown at the end.' $dim)
    [void](Add-Control $p 'Label' 14 262 500 40 'If you choose FreeMyXe, keep XeXMenu. You need it to open Aurora.' $dim)

    $p = $w.Pages[4]
    $w.Summary = Add-Control $p 'Label' 14 14 500 200
    [void](Add-Control $p 'Label' 14 236 500 60 'Click Build USB to start. When it finishes, the steps for the Xbox open by themselves. Use Back to change anything.' $dim)

    $cancel = Add-Button $f 16 376 90 'Cancel'; $cancel.DialogResult = 'Cancel'; $f.CancelButton = $cancel
    $w.Back = Add-Button $f 338 376 90 'Back'
    $w.Next = Add-Button $f 436 376 108 'Next' -Primary
    $f.AcceptButton = $w.Next

    $refresh.Add_Click({ Update-GuideDrives })
    $w.Drive.Add_SelectedIndexChanged({ $script:Wz.Keep.Checked = $true; $script:Wz.Erase.Checked = $false; Update-GuideDriveInfo })
    $w.Erase.Add_CheckedChanged({ Update-GuideDriveInfo })
    $w.Back.Add_Click({ if ($script:Wz.Page -gt 0) { Set-GuidePage ($script:Wz.Page - 1) } })
    $w.Next.Add_Click({ Step-Guide })
    Update-GuideDrives
    Set-GuidePage 0
    $f.ResumeLayout($false); $f.PerformLayout()
    [void]$f.ShowDialog($form)
    $f.Dispose()

    if ($w.Result -eq 'Restart') { $form.Close(); return }
    if ($w.Result -ne 'Build') { return }
    $g = Get-GuideChoice
    $cboDrive.SelectedIndex = $w.Drive.SelectedIndex      # also clears the erase tick
    $chkFormat.Checked = $g.Erase
    $rdoAvatar.Checked = $g.Method -eq 'Avatar'; $rdoBlitz.Checked = $g.Method -eq 'Blitz'; $rdoBoth.Checked = $false
    $rdoXeU.Checked = $g.Payload -eq 'XeUnshackle'; $rdoFmx.Checked = $g.Payload -eq 'FreeMyXe'
    $chkXex.Checked = $g.XeXMenu; $chkAur.Checked = $g.Aurora; $chkSys.Checked = $g.Update; $chkRb3.Checked = $g.Rb3
    $chkDl.Checked = $false; $chkDirs.Checked = $false
    Start-Build
}

function Set-Busy {
    param([bool]$Busy)
    foreach ($p in $pDrive, $pExploit, $pPayload, $pExtra, $btnGuide, $btnCheck, $btnEject) { $p.Enabled = -not $Busy }
    $btnBuild.Text = if ($Busy) { 'Cancel' } else { 'Build USB' }
    $btnBuild.Enabled = $true
}

function Start-Build {
    $drive = Get-SelectedDrive
    if (-not $drive -and -not (Test-FolderSelected)) { [void](Show-Message 'Choose a USB drive first.'); return }
    if (-not $drive) { if (-not (Select-TargetFolder)) { return } }
    elseif (-not $chkFormat.Checked -and $drive.FileSystem -ne 'FAT32') {
        [void](Show-Message 'This drive is not FAT32, and the exploit only works from FAT32. Tick "Erase the drive and format it as FAT32 first", or pick another drive.' 'Warning'); return
    }
    if ($drive -and $chkFormat.Checked -and -not (Confirm-Erase $drive)) { return }

    $extras = @()
    if ($chkXex.Checked) { $extras += 'XeXMenu' }
    if ($chkAur.Checked) { $extras += 'Aurora' }
    if ($chkDl.Checked)  { $extras += 'DashLaunch' }
    if ($chkSys.Checked) { $extras += 'SysUpdate' }
    if ($chkRb3.Checked) { $extras += 'RB3DX' }
    $opt = @{
        Avatar = -not $rdoBlitz.Checked; Blitz = -not $rdoAvatar.Checked
        Payload = $(if ($rdoFmx.Checked) { 'FreeMyXe' } else { 'XeUnshackle' })
        Extras = $extras; Folders = $chkDirs.Checked; Format = [bool]($drive -and $chkFormat.Checked)
        Drive = $drive; Root = $(if (-not $drive) { $script:Folder } elseif ($drive.Letter) { "$($drive.Letter):\" } else { '' })
        Cache = $CacheDir
    }
    Start-Work 'Invoke-XbBuild' $opt
}

function Start-Work {
    # Runs a core function in the background. Complete-Work picks up the result.
    param([string]$Function, [hashtable]$Opt)
    $sync = [hashtable]::Synchronized(@{ Queue = (New-Object 'Collections.Concurrent.ConcurrentQueue[object]'); Percent = 0; Status = 'Starting...'; Cancel = $false; Success = $false; Error = ''; Root = ''; Skipped = @(); Touched = $false; Updates = @(); UpdateOpt = $null; Problems = 0; Offline = $false })
    $log.Clear()
    $rs = [RunspaceFactory]::CreateRunspace(); $rs.Open()
    $ps = [PowerShell]::Create(); $ps.Runspace = $rs
    [void]$ps.AddScript($Core.ToString() + "`r`n$Function `$args[0] `$args[1]").AddArgument($sync).AddArgument($Opt)
    $script:Job = @{ PS = $ps; Runspace = $rs; Sync = $sync; Opt = $Opt; Check = ($Function -eq 'Invoke-XbCheck'); Handle = $ps.BeginInvoke() }
    Set-Busy $true
    $timer.Start()
}

function Start-Check {
    param($Drive, [string]$Root)
    Start-Work 'Invoke-XbCheck' @{ Root = $Root; Drive = $Drive }
}

function Complete-Check {
    param($Job, [string]$ErrorText)
    if ($ErrorText) { $lblStatus.Text = 'The check did not finish.'; Add-LogLine $ErrorText 'Bad'; return }
    $n = $Job.Sync.Problems; $up = @($Job.Sync.Updates)
    $lblStatus.Text = if ($n) { "$n problem(s) found." } elseif ($up.Count) { "$($up.Count) update(s) available." } elseif ($Job.Sync.Offline) { 'No problems found. Could not look for updates.' } else { 'No problems found.' }
    if (-not $up.Count -or -not $Job.Sync.UpdateOpt) { return }
    $q = "Newer versions are available:`r`n`r`n$($up -join "`r`n")`r`n`r`nDownload them, update the drive and delete the old files? Your other files stay. Nothing is erased."
    if ((Show-Message $q 'Question' 'YesNo') -ne 'Yes') { Add-LogLine 'Not updated. Click Check drive whenever you want to update.'; return }
    $opt = $Job.Sync.UpdateOpt
    $opt.Folders = $false; $opt.Format = $false; $opt.Cache = $CacheDir
    $opt.Drive = $Job.Opt.Drive; $opt.Root = $Job.Opt.Root; $opt.IsUpdate = $true
    Start-Work 'Invoke-XbBuild' $opt
}

function Complete-Build {
    $timer.Stop()
    $j = $script:Job
    $err = $j.Sync.Error
    try { [void]$j.PS.EndInvoke($j.Handle) } catch { if (-not $err) { $err = $_.Exception.GetBaseException().Message } }
    $j.PS.Dispose(); $j.Runspace.Dispose()
    $script:Job = $null
    Set-Busy $false
    $bar.Value = 0
    if ($j.Check) { Complete-Check $j $err; return }
    if ($j.Sync.Success) {
        $where = if (Test-FolderSelected) { 'The folder is' } else { 'The USB drive is' }
        $lblStatus.Text = "Done. $where ready."
        Add-LogLine "Done. $where ready." 'Head'
        $skip = @($j.Sync.Skipped)
        if ($skip.Count) { Add-LogLine "Left out: $($skip -join ', '). See the notes above. The exploit itself is complete." 'Warn' }
        Update-DriveList -PreferLetter $j.Sync.Root.Substring(0, 1)
        if ($j.Opt.IsUpdate) { Add-LogLine 'Updated. The Xbox steps are the same as before.' } else { Show-Steps }
    } else {
        if (-not $err) { $err = 'The build stopped without a reason being reported.' }
        $lblStatus.Text = 'Not finished. See the log.'
        Add-LogLine $err 'Bad'
        if (-not (Test-FolderSelected)) { Update-DriveList }
        if ($err -notlike 'Cancelled.*' -or $j.Sync.Touched) { [void](Show-Message $err 'Error') }
    }
}

$timer = New-Object Windows.Forms.Timer
$timer.Interval = 120
$timer.Add_Tick({
    $j = $script:Job
    if (-not $j) { return }
    $finished = $j.Handle.IsCompleted       # read before draining so no line is lost
    $m = $null
    while ($j.Sync.Queue.TryDequeue([ref]$m)) { Add-LogLine $m.Text $m.Kind }
    $lblStatus.Text = if ($j.Sync.Cancel) { 'Cancelling...' } else { $j.Sync.Status }
    $bar.Value = [Math]::Max(0, [Math]::Min(100, $j.Sync.Percent))
    if ($finished) { Complete-Build }
})

$btnBuild.Add_Click({
    if ($script:Job) { $script:Job.Sync.Cancel = $true; $btnBuild.Enabled = $false }
    else { Start-Build }
})
$btnRefresh.Add_Click({ Update-DriveList })
$cboDrive.Add_SelectedIndexChanged({ $chkFormat.Checked = $false; Update-DriveInfo })
$chkFormat.Add_CheckedChanged({
    if ($chkFormat.Checked -and -not (Test-Admin)) {
        $chkFormat.Checked = $false
        if (Restart-AsAdmin) { $form.Close(); return }
    }
    Update-DriveInfo
})
$btnSteps.Add_Click({ Show-Steps })
$btnGuide.Add_Click({ Show-Guide })
$btnShortcut.Add_Click({ New-DesktopShortcut })
$btnCache.Add_Click({
    try { New-Item -ItemType Directory -Path $CacheDir -Force | Out-Null; Start-Process explorer.exe "`"$CacheDir`"" }
    catch { Add-LogLine "Could not open the downloads folder: $($_.Exception.Message)" 'Bad' }
})
$btnCheck.Add_Click({
    $d = Get-SelectedDrive
    if ($d) {
        if (-not $d.Letter) { [void](Show-Message 'This drive has no drive letter, so there is nothing to check yet.'); return }
        $root = "$($d.Letter):\"
    } elseif (Test-FolderSelected) { if (-not (Select-TargetFolder)) { return }; $root = $script:Folder }
    else { [void](Show-Message 'Choose a USB drive first.'); return }
    if ($d) {
        try { Assert-SameDisk $d -CheckLetter } catch { [void](Show-Message $_.Exception.Message 'Warning'); return }
        if ($d.FileSystem -ne 'FAT32') { [void](Show-Message "The drive is $($d.FileSystem), and it has to be FAT32." 'Warning'); return }
    }
    Start-Check $d $root
})
$btnEject.Add_Click({
    $d = Get-SelectedDrive
    if (-not $d -or -not $d.Letter) { [void](Show-Message 'Choose a USB drive first.'); return }
    try {
        Assert-SameDisk $d -CheckLetter
        (New-Object -ComObject Shell.Application).Namespace(17).ParseName("$($d.Letter):").InvokeVerb('Eject')
        Start-Sleep -Seconds 2
        if ((New-Object IO.DriveInfo("$($d.Letter):\")).IsReady) { $lblStatus.Text = 'Not ejected. Use Safely Remove Hardware in the taskbar instead.' }
        else { $lblStatus.Text = "$($d.Letter): is ejected. You can unplug it."; Update-DriveList }
    } catch { Add-LogLine "Could not eject: $($_.Exception.Message)" 'Bad' }
})
$form.Add_FormClosing({
    param($s, $e)
    if ($script:Job) {
        $e.Cancel = $true
        [void](Show-Message 'A build is still running. Click Cancel and let it stop first.' 'Warning')
    }
})
$form.Add_Shown({
    Set-TaskbarIcon $form.Handle
    Update-DriveList
    Add-LogLine 'New to this? Click Guide me. Otherwise pick a drive, check the options and click Build USB.' 'Head'
    Add-LogLine 'Keep the console off the internet whenever the exploit runs.' 'Warn'
    if ($Guide) { Show-Guide; return }
    # A drive that is already set up gets checked for updates straight away.
    $d = Get-SelectedDrive
    if ($d -and $d.Letter -and $d.FileSystem -eq 'FAT32' -and (Test-Path -LiteralPath "$($d.Letter):\BadUpdatePayload\default.xex")) { Start-Check $d "$($d.Letter):\" }
})

$form.ResumeLayout($false); $form.PerformLayout()
[void]$form.ShowDialog()
$timer.Dispose()
$form.Dispose()
