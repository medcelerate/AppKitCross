<#
.SYNOPSIS
Wraps a folder from `swift package bundle` in a per-user Windows installer (Inno Setup).

.DESCRIPTION
ADR-0056. Reads the folder's Info.plist (name, version, bundle identifier, executable, icon),
writes an Inno Setup script beside the output and compiles it with ISCC into
`<Name>-<label>-windows-<arch>-setup.exe` plus a `.sha256` sidecar. The installer:

- installs for the current user under %LOCALAPPDATA%\Programs\<Name>, with no administrator
  rights and no UAC prompt (PrivilegesRequired=lowest, never per-machine);
- puts a shortcut in the user's Start menu that carries the AppUserModelID the port's
  UserNotifications code expects (the bundle identifier) and a toast activator CLSID, and
  seeds HKCU\Software\Classes\AppUserModelId\<id> with the same CLSID, so toasts work from
  the first launch and the app finds its shortcut already right (ADR-0043);
- upgrades in place: the same AppId (derived from the bundle identifier) and version-free
  file copy make a newer installer replace an older install, closing a running app first;
- uninstalls through Settings > Apps: files, the shortcut and the HKCU keys go; the app's
  data under %LOCALAPPDATA% stays.

The executable swift-build links has no icon resource, so when the folder has only a PNG
icon the script writes `<icon>.ico` (PNG-compressed, 16 to 256 px) into the folder first;
the shortcut, the uninstall entry and the setup wizard use it, and the port's file-type
registration finds it too.

With -Certificate (a .pfx) and -CertificatePassword the executable in the folder, the
installer and its uninstaller are Authenticode-signed with signtool (Windows SDK), RFC 3161
time-stamped. Without a certificate everything is unsigned and SmartScreen warns on the
first run, exactly as it does for the bare executable from the zip.

.PARAMETER Folder
The bundled folder (`.build\bundle\<Name>`), exactly as it is zipped.

.PARAMETER Output
Where the installer, its sidecar and the generated .iss go (default: the folder's parent).

.PARAMETER Label
The version part of the file name (default: CFBundleShortVersionString), e.g. `0.1.0+g732954a`.

.PARAMETER Publisher
Shown by the installer, in Settings > Apps and in the file's version resource.

.PARAMETER Url
The product's web page (installer and Settings > Apps links).

.PARAMETER LicenseFile
A text or RTF file shown before installation.

.PARAMETER AppId
The Inno Setup AppId, which identifies an install across versions. Default: a GUID derived
from the bundle identifier, so it is stable without being written down.

.PARAMETER ToastActivatorClsid
The COM class the shell uses for notification clicks. Default: derived from the bundle
identifier the same way (the port's shim reuses whatever CLSID the registry has).

.PARAMETER Iscc
Path to ISCC.exe (default: Inno Setup 6 in Program Files, Program Files (x86), the user's
Programs folder, or PATH). Install it with `winget install --id JRSoftware.InnoSetup -e`.

.EXAMPLE
pwsh tools\windows\make-installer.ps1 -Folder .build\bundle\MyApp -Publisher "Me" -Url https://example.com
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Folder,
    [string]$Output,
    [string]$Label,
    [string]$Publisher = "",
    [string]$Url = "",
    [string]$LicenseFile,
    [string]$Icon,
    [string]$AppId,
    [string]$ToastActivatorClsid,
    [string]$Certificate,
    [string]$CertificatePassword,
    [string]$TimestampUrl = "http://timestamp.digicert.com",
    [string]$Iscc,
    [string]$MinVersion = "10.0.17763"
)
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

if (-not $IsWindows) { throw "Inno Setup runs on Windows; make the installer on the Windows PC or in Windows CI." }
$folderPath = (Resolve-Path $Folder).Path.TrimEnd('\')
$folderName = Split-Path $folderPath -Leaf
if (-not $Output) { $Output = Split-Path $folderPath -Parent }
New-Item -ItemType Directory -Force $Output | Out-Null
$Output = (Resolve-Path $Output).Path

# --- Info.plist -----------------------------------------------------------------------------
$plistPath = @((Join-Path $folderPath "Info.plist"), (Join-Path $folderPath "Resources\Info.plist")) | Where-Object { Test-Path $_ } | Select-Object -First 1
$plist = if ($plistPath) { Get-Content $plistPath -Raw } else { "" }
function Get-PlistString([string]$key) {
    if ($plist -match "<key>$([regex]::Escape($key))</key>\s*<string>([^<]*)</string>") { return $Matches[1].Trim() }
    return $null
}
$exes = @(Get-ChildItem $folderPath -Filter *.exe -File)
$exeName = Get-PlistString "CFBundleExecutable"
if ($exeName) { $exeName = "$exeName.exe" }
elseif ($exes.Count -eq 1) { $exeName = $exes[0].Name }
else { throw "no CFBundleExecutable in the Info.plist and $($exes.Count) .exe files in $folderPath" }
if (-not (Test-Path (Join-Path $folderPath $exeName))) { throw "no $exeName in $folderPath" }
$baseName = [IO.Path]::GetFileNameWithoutExtension($exeName)
$name = Get-PlistString "CFBundleDisplayName"
if (-not $name) { $name = Get-PlistString "CFBundleName" }
if (-not $name) { $name = $baseName }
$version = Get-PlistString "CFBundleShortVersionString"
if (-not $version) { $version = "0.0.0" }
if (-not $Label) { $Label = $version }
# The port's identity: CFBundleIdentifier, else "AppKitCross.<exe>" (ADR-0045), which is
# also the AppUserModelID its UserNotifications registers (ADR-0043).
$bundleId = Get-PlistString "CFBundleIdentifier"
if (-not $bundleId) { $bundleId = "AppKitCross.$baseName" }
if (-not $Publisher) { $Publisher = $name }
# Inno's VersionInfoVersion wants up to four numbers.
$numeric = @([regex]::Matches($version, '\d+') | ForEach-Object { [int]$_.Value } | Select-Object -First 4)
while ($numeric.Count -lt 4) { $numeric += 0 }
$versionInfo = $numeric -join "."

# --- Stable GUIDs from the bundle identifier (RFC 4122 version 5, SHA-1) --------------------
function New-DerivedGuid([string]$text) {
    $namespace = [guid]"6ba7b811-9dad-11d1-80b4-00c04fd430c8"   # the URL namespace
    $ns = $namespace.ToByteArray()
    # Guid.ToByteArray is little-endian in the first three fields; the RFC hashes network order.
    [array]::Reverse($ns, 0, 4); [array]::Reverse($ns, 4, 2); [array]::Reverse($ns, 6, 2)
    $sha1 = [System.Security.Cryptography.SHA1]::Create()
    try { $hash = $sha1.ComputeHash([byte[]]($ns + [Text.Encoding]::UTF8.GetBytes($text))) } finally { $sha1.Dispose() }
    $bytes = $hash[0..15]
    $bytes[6] = ($bytes[6] -band 0x0F) -bor 0x50
    $bytes[8] = ($bytes[8] -band 0x3F) -bor 0x80
    [array]::Reverse($bytes, 0, 4); [array]::Reverse($bytes, 4, 2); [array]::Reverse($bytes, 6, 2)
    return [guid]::new([byte[]]$bytes)
}
if (-not $AppId) { $AppId = (New-DerivedGuid "appkitcross:installer:$bundleId").ToString().ToUpperInvariant() }
if (-not $ToastActivatorClsid) { $ToastActivatorClsid = (New-DerivedGuid "appkitcross:toast-activator:$bundleId").ToString().ToUpperInvariant() }
$AppId = $AppId.Trim('{', '}'); $ToastActivatorClsid = $ToastActivatorClsid.Trim('{', '}')

# --- Icon: an .ico in the folder, else one made from the PNG ---------------------------------
$iconBase = Get-PlistString "CFBundleIconFile"
if ($iconBase) { $iconBase = [IO.Path]::GetFileNameWithoutExtension($iconBase) } else { $iconBase = $name }
if ($Icon) {
    $iconPath = (Resolve-Path $Icon).Path
    if ((Split-Path $iconPath -Parent) -ne $folderPath) { Copy-Item $iconPath $folderPath -Force; $iconPath = Join-Path $folderPath (Split-Path $iconPath -Leaf) }
} else {
    $iconPath = @((Join-Path $folderPath "$iconBase.ico"), (Join-Path $folderPath "$baseName.ico")) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $iconPath) {
        $png = @((Join-Path $folderPath "$iconBase.png"), (Join-Path $folderPath "$baseName.png")) | Where-Object { Test-Path $_ } | Select-Object -First 1
        if (-not $png) { $pngs = @(Get-ChildItem $folderPath -Filter *.png -File); if ($pngs.Count -eq 1) { $png = $pngs[0].FullName } }
        if ($png) {
            $iconPath = Join-Path $folderPath ([IO.Path]::GetFileNameWithoutExtension($png) + ".ico")
            Add-Type -AssemblyName System.Drawing
            $source = [System.Drawing.Image]::FromFile($png)
            try {
                $images = @()
                foreach ($size in @(256, 128, 64, 48, 32, 16)) {
                    $bitmap = New-Object System.Drawing.Bitmap $size, $size
                    $g = [System.Drawing.Graphics]::FromImage($bitmap)
                    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                    $g.Clear([System.Drawing.Color]::Transparent)
                    $g.DrawImage($source, 0, 0, $size, $size)
                    $g.Dispose()
                    $stream = New-Object IO.MemoryStream
                    $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
                    $bitmap.Dispose()
                    $images += , @{ Size = $size; Bytes = $stream.ToArray() }
                    $stream.Dispose()
                }
            } finally { $source.Dispose() }
            # ICONDIR + ICONDIRENTRY per image, then the PNG streams (Vista and later read PNG entries).
            $out = New-Object IO.MemoryStream
            $writer = New-Object IO.BinaryWriter $out
            $writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$images.Count)
            $offset = 6 + 16 * $images.Count
            foreach ($image in $images) {
                $dim = if ($image.Size -ge 256) { 0 } else { $image.Size }
                $writer.Write([byte]$dim); $writer.Write([byte]$dim); $writer.Write([byte]0); $writer.Write([byte]0)
                $writer.Write([uint16]1); $writer.Write([uint16]32)
                $writer.Write([uint32]$image.Bytes.Length); $writer.Write([uint32]$offset)
                $offset += $image.Bytes.Length
            }
            foreach ($image in $images) { $writer.Write($image.Bytes) }
            $writer.Flush()
            [IO.File]::WriteAllBytes($iconPath, $out.ToArray())
            $writer.Dispose(); $out.Dispose()
            Write-Host "Made $(Split-Path $iconPath -Leaf) from $(Split-Path $png -Leaf) ($($images.Count) sizes)"
        }
    }
}
$iconLeaf = if ($iconPath) { Split-Path $iconPath -Leaf } else { "" }

# --- Tools ------------------------------------------------------------------------------------
if (-not $Iscc) {
    $candidates = @()
    $bases = @(${env:ProgramFiles(x86)}, $env:ProgramFiles)
    if ($env:LOCALAPPDATA) { $bases += Join-Path $env:LOCALAPPDATA "Programs" }
    foreach ($base in $bases) {
        if ($base) { $candidates += Join-Path $base "Inno Setup 6\ISCC.exe" }
    }
    $Iscc = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $Iscc) { $cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue; if ($cmd) { $Iscc = $cmd.Source } }
    if (-not $Iscc) { throw "ISCC.exe (Inno Setup 6) not found; install it with: winget install --id JRSoftware.InnoSetup -e" }
}
$signtool = $null
if ($Certificate) {
    $Certificate = (Resolve-Path $Certificate).Path
    $cmd = Get-Command signtool.exe -ErrorAction SilentlyContinue
    if ($cmd) { $signtool = $cmd.Source }
    elseif (${env:ProgramFiles(x86)}) {
        $kits = Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\bin"
        $found = @(Get-ChildItem (Join-Path $kits "*\x64\signtool.exe") -ErrorAction SilentlyContinue | Sort-Object FullName -Descending)
        if ($found.Count) { $signtool = $found[0].FullName }
    }
    if (-not $signtool) { throw "signtool.exe not found (Windows SDK); it is needed to sign with $Certificate" }
    # The executable first, so the installed app is signed too.
    & $signtool sign /f $Certificate /p $CertificatePassword /fd SHA256 /tr $TimestampUrl /td SHA256 (Join-Path $folderPath $exeName)
    if ($LASTEXITCODE -ne 0) { throw "signtool failed on $exeName ($LASTEXITCODE)" }
    Write-Host "Signed $exeName"
}

# --- The script ------------------------------------------------------------------------------
$arch = if ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture -eq "Arm64") { "arm64" } else { "x86_64" }
$archAllowed = if ($arch -eq "arm64") { "arm64" } else { "x64compatible" }
$outputBase = "$name-$Label-windows-$arch-setup"
function Esc([string]$s) { return $s.Replace('{', '{{') }   # a literal brace in an Inno string
$lines = @(
    "; Generated by AppKitCross tools/windows/make-installer.ps1 (ADR-0056) for $folderName; not hand-edited.",
    "[Setup]",
    "AppId={{$AppId}",
    "AppName=$(Esc $name)",
    "AppVersion=$(Esc $version)",
    "AppVerName=$(Esc $name) $(Esc $version)",
    "AppPublisher=$(Esc $Publisher)",
    "VersionInfoVersion=$versionInfo",
    "VersionInfoProductTextVersion=$(Esc $version)",
    "DefaultDirName={autopf}\$(Esc $name)",
    "DisableProgramGroupPage=yes",
    "DisableDirPage=no",
    "PrivilegesRequired=lowest",
    "ArchitecturesAllowed=$archAllowed",
    "ArchitecturesInstallIn64BitMode=$archAllowed",
    "MinVersion=$MinVersion",
    "OutputDir=$Output",
    "OutputBaseFilename=$outputBase",
    "Compression=lzma2/max",
    "SolidCompression=yes",
    "WizardStyle=modern",
    "CloseApplications=yes",
    "CloseApplicationsFilter=*.exe,*.dll",
    "RestartApplications=no",
    "UninstallDisplayName=$(Esc $name)",
    "ShowLanguageDialog=no"
)
if ($Url) { $lines += @("AppPublisherURL=$(Esc $Url)", "AppSupportURL=$(Esc $Url)", "AppUpdatesURL=$(Esc $Url)") }
if ($LicenseFile) { $lines += "LicenseFile=$((Resolve-Path $LicenseFile).Path)" }
if ($iconLeaf) { $lines += @("SetupIconFile=$iconPath", "UninstallDisplayIcon={app}\$iconLeaf") } else { $lines += "UninstallDisplayIcon={app}\$exeName" }
if ($signtool) {
    $lines += @("SignTool=appkitcross", "SignedUninstaller=yes")
}
$lines += @(
    "",
    "[Languages]",
    "Name: ""english""; MessagesFile: ""compiler:Default.isl""",
    "",
    "[Tasks]",
    "Name: ""desktopicon""; Description: ""{cm:CreateDesktopIcon}""; GroupDescription: ""{cm:AdditionalIcons}""; Flags: unchecked",
    "",
    "[Files]",
    "Source: ""$folderPath\*""; DestDir: ""{app}""; Flags: ignoreversion recursesubdirs createallsubdirs",
    "",
    "[Icons]"
)
$iconParam = if ($iconLeaf) { "; IconFilename: ""{app}\$iconLeaf""" } else { "" }
$lines += "Name: ""{userprograms}\$(Esc $name)""; Filename: ""{app}\$exeName""$iconParam; AppUserModelID: ""$(Esc $bundleId)""; AppUserModelToastActivatorCLSID: ""$ToastActivatorClsid"""
$lines += "Name: ""{userdesktop}\$(Esc $name)""; Filename: ""{app}\$exeName""$iconParam; AppUserModelID: ""$(Esc $bundleId)""; Tasks: desktopicon"
$aumidKey = "Software\Classes\AppUserModelId\$(Esc $bundleId)"
$lines += @(
    "",
    "[Registry]",
    "; What the port's UserNotifications would write on first use (ADR-0043), seeded so the",
    "; shell knows the app before its first toast and the app reuses this activator CLSID.",
    "Root: HKCU; Subkey: ""$aumidKey""; ValueType: string; ValueName: ""DisplayName""; ValueData: ""$(Esc $name)""; Flags: uninsdeletekey",
    "Root: HKCU; Subkey: ""$aumidKey""; ValueType: string; ValueName: ""CustomActivator""; ValueData: ""{{$ToastActivatorClsid}""",
    "; The app registers LocalServer32 under the activator at run time; uninstall removes it.",
    "Root: HKCU; Subkey: ""Software\Classes\CLSID\{{$ToastActivatorClsid}""; Flags: uninsdeletekey dontcreatekey"
)
if ($iconLeaf) { $lines += "Root: HKCU; Subkey: ""$aumidKey""; ValueType: string; ValueName: ""IconUri""; ValueData: ""{app}\$iconLeaf""" }
$lines += @(
    "",
    "[Run]",
    "Filename: ""{app}\$exeName""; Description: ""{cm:LaunchProgram,$(Esc $name)}""; Flags: nowait postinstall skipifsilent"
)
$iss = Join-Path $Output "$name-setup.iss"
Set-Content -Path $iss -Value ($lines -join "`r`n") -Encoding utf8
Write-Host "Wrote $iss"

# --- Compile -----------------------------------------------------------------------------------
$isccArgs = @("/Qp", $iss)
if ($signtool) {
    # Inno's placeholders: $f the file to sign, $q a quote. The password is on this command line only.
    # Inno reads `$` in the command as a placeholder, so a literal one is `$$`; the password
    # is quoted with $q so a space in it stays one argument.
    function InnoLiteral([string]$s) { return $s -replace '\$', '$$$$' }
    $define = '/Sappkitcross=$q' + (InnoLiteral $signtool) + '$q sign /f $q' + (InnoLiteral $Certificate) + '$q /p $q' + (InnoLiteral $CertificatePassword) + '$q /fd SHA256 /tr ' + $TimestampUrl + ' /td SHA256 $f'
    $isccArgs = @($define) + $isccArgs
}
Write-Host "ISCC $iss"
& $Iscc @isccArgs
if ($LASTEXITCODE -ne 0) { throw "ISCC failed ($LASTEXITCODE)" }
$setup = Join-Path $Output "$outputBase.exe"
if (-not (Test-Path $setup)) { throw "ISCC reported success but $setup is not there" }
$hash = (Get-FileHash -Algorithm SHA256 $setup).Hash.ToLowerInvariant()
Set-Content -Path "$setup.sha256" -Value "$hash  $outputBase.exe`n" -NoNewline -Encoding ascii
$size = [math]::Round((Get-Item $setup).Length / 1MB, 1)
Write-Host ""
Write-Host "Installer: $setup ($size MB)"
Write-Host "SHA-256:   $hash"
Write-Host "AppId:     {$AppId}  AppUserModelID: $bundleId  toast activator: {$ToastActivatorClsid}"
Write-Host "Signed:    $(if ($signtool) { 'yes' } else { 'no (SmartScreen will warn)' })"
exit 0
