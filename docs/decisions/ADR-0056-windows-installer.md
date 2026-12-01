# ADR-0056: A Windows installer for a bundled app

Status: accepted (2026-11-30). Extends ADR-0046 and ADR-0055.

## Context

ADR-0055 ends with a zip: a folder a tester unpacks anywhere and starts by double-clicking
the executable. That is right for a first test build and wrong for anything after it. A zip
has no entry in Settings > Apps, no Start-menu entry, no way to upgrade except deleting the
old folder, and no shortcut carrying the AppUserModelID that ADR-0043 found Windows requires
before it displays an unpackaged app's toasts (the port makes that shortcut itself the first
time a notification is needed, then has to wait for the shell to index it). Sibyl's tag-driven
release workflow was also Mac-only: a `v*` tag produced a signed, notarized DMG and a GitHub
Release with nothing for Windows on it.

The candidates were MSIX, an MSI through WiX, and Inno Setup.

## Decision

### Inno Setup, per user, from a script in `tools/windows/`

`tools/windows/make-installer.ps1 -Folder .build\bundle\<Name>` reads the bundled folder's
Info.plist, writes an Inno Setup script and compiles it with ISCC into
`<Name>-<label>-windows-<arch>-setup.exe` with a `.sha256` sidecar. The installer:

| Requirement | How |
| --- | --- |
| Install without administrator rights | `PrivilegesRequired=lowest`, always per user, under `%LOCALAPPDATA%\Programs\<Name>`; no UAC prompt, no per-machine option (a per-machine install would put the shortcut in the common Programs folder, where the port's own shortcut logic does not look, and a second shortcut would appear) |
| Start-menu shortcut the toast code expects | `[Icons]` with `AppUserModelID` = the bundle identifier (the port's identity, ADR-0045) and `AppUserModelToastActivatorCLSID`; `[Registry]` seeds `HKCU\Software\Classes\AppUserModelId\<id>` with `DisplayName`, `IconUri` and the same `CustomActivator`. The shim (ADR-0043) reuses a `CustomActivator` it finds and accepts a shortcut whose ID, target and CLSID already match, so nothing is rewritten at first launch and no toast is lost to the shell's indexing delay |
| Uninstall | Inno's uninstaller, listed in Settings > Apps; removes the files, the shortcut and the two HKCU keys (`uninsdeletekey`, the CLSID key with `dontcreatekey` since the app writes `LocalServer32` at run time); the app's data under `%LOCALAPPDATA%` stays |
| Upgrade in place | a stable `AppId` (a version-5 GUID derived from the bundle identifier, so it needs no file to remember it) and `ignoreversion` on the files; `CloseApplications=yes` closes a running copy first |
| Unsigned installers | without a certificate the installer is unsigned and SmartScreen shows "Windows protected your PC" on first run, as it does for the bare executable; with `-Certificate <pfx> -CertificatePassword` the app's executable, the installer and its uninstaller are Authenticode-signed with the Windows SDK's signtool and RFC 3161 time-stamped. The release workflow passes a certificate only when its secret exists, mirroring the Mac job's optional Developer ID |
| Icon | swift-build embeds no icon resource, so a folder with only a PNG gets `<icon>.ico` (PNG-compressed, 16 to 256 px) written beside the executable; the shortcut, Settings > Apps and the wizard use it, and the port's file-type registration (ADR-0045) finds it |

Why not the alternatives:

- **MSIX** is the modern package and gives per-user install, clean uninstall and in-place
  upgrade for free, but it cannot be installed unsigned (a self-signed certificate has to be
  trusted on each machine first, or Developer Mode turned on), and its toast identity is the
  package's, not a shortcut's: the port's unpackaged-app path (`SetCurrentProcessExplicitAppUserModelID`,
  HKCU `AppUserModelId`, the `.lnk`) would have to be replaced by the packaged-app one, its
  COM activator declared in the manifest, and the app would run in the MSIX container with
  virtualized AppData and registry. Right for a store build later; wrong for unsigned tester
  builds now.
- **WiX/MSI** can do everything in the table, but per-user MSI needs `ALLUSERS=2` and
  `MSIINSTALLPERUSER` juggling, shortcut properties are `ShortcutProperty` elements by
  property key, and the authoring is several files. It buys nothing over Inno for a
  single-folder app and costs more to keep right.
- **Inno Setup** has `AppUserModelID` and `AppUserModelToastActivatorCLSID` as first-class
  shortcut parameters, `PrivilegesRequired=lowest`, an uninstaller and `SignTool` integration,
  and is preinstalled on GitHub's `windows-2022` image (6.7.1); on a PC it is one `winget`
  command.

The step is a script rather than a bundle-plugin flag because it runs an external tool the
toolchain does not ship, and it belongs to the port rather than to the app because the
shortcut and registry shape is the port's convention (ADR-0043, ADR-0045): every dependent
gets the same correct installer from one place.

### The app's release workflow

Sibyl's `release.yml` gains a `windows` job (windows-2022, Swift 6.2, `-j 1`) beside the Mac
job: stamp the tag's version into `Resources/Info.plist`, restore the optional TurboActivate
DLL and code-signing certificate from secrets, run `Scripts/package_windows.ps1 -Verify
-Installer` (bundle, `BUILD-INFO.txt`, zip, `verify-bundle.ps1`, this script), upload the zip,
the installer and both sidecars as a run artifact and optionally to Backblaze. A `publish`
job then creates the GitHub Release with the DMG and the Windows files; it runs when the Mac
job succeeded even if the Windows job did not, and says in the notes what is missing, so a
Windows failure never blocks the Mac release but is never silent. Sibyl's `windows.yml` stays
as the pull-request check of the same script.

Sibyl's manifest now pins the port by revision (`APPKITCROSS_BRANCH` floats it again) rather
than tracking `main`: a release built from a tag has to name the port it was built with, and
`Package.resolved`, written on a Mac where the port is not a dependency, never carried the pin.

## Verification

- CI: Sibyl's release workflow, run by hand on `windows-2022` (run 46539459887 at Sibyl
  39d2c87, port 2758155), built `Sibyl-0.1.0+g39d2c87-windows-x86_64-setup.exe` (42.5 MB,
  unsigned) and the zip, passed `verify-bundle.ps1` and uploaded both with their `.sha256`
  sidecars. A second run at Sibyl d78fb28 (46546114167) passed both the DMG and the
  Windows job.
- Evan's PC (Windows 11 25H2, build 26200), with that run's artifact:
  - Both checksums matched their sidecars.
  - Started from Explorer, the installer raised no UAC prompt, proposed
    `%LOCALAPPDATA%\Programs\Sibyl` and showed the Sibyl icon. "Launch Sibyl" started the
    app with no console (PE subsystem 2) and the Sibyl window icon.
  - Started from the Start-menu shortcut, the app also ran with no console.
  - The shortcut reads back `System.AppUserModel.ID` = `live.clockworks.sibyl`, with the
    derived ToastActivatorCLSID. The HKCU `AppUserModelId` key carries `DisplayName`,
    `IconUri` and the same `CustomActivator`.
  - A toast posted to that ID from PowerShell showed at once, titled Sibyl with its icon.
    There was no indexing delay.
  - Running the same installer again while Sibyl ran:
    - skipped the folder page and offered to close Sibyl;
    - reinstalled into the same folder and relaunched the app;
    - left one shortcut and one HKCU uninstall entry (Sibyl 0.1.0, publisher Clockworks),
      with nothing under HKLM.
  - The uninstaller removed the folder, the shortcut, the `AppUserModelId` key and the
    uninstall entry. `%LOCALAPPDATA%\Sibyl` stayed.

Not covered, or seen and left alone:

- **SmartScreen untested.** Files fetched with `gh run download` carry no Mark of the Web,
  so SmartScreen never checked the installer. The "unknown publisher" path still needs a
  browser download of an unsigned build.
- **First launch minimized.** The window started from the wizard's last page came up
  minimized. The `[Run]` entry uses Inno's default show command, and a launch from the
  Start menu came up normally. This is probably the wizard keeping the foreground, but it
  was seen once and the cause is not confirmed.
- **Stock wizard artwork.** The Completing page shows Inno's stock side image.
  `WizardImageFile` and `WizardSmallImageFile` generated from the app icon would brand it.
  This is a cosmetic follow-up.
- **No uninstall-complete message.** The tester saw no message after uninstalling
  interactively. Inno normally shows one; whether it was dismissed or never shown is
  unconfirmed. Removal itself was complete.

## Consequences

- Any dependent gets a per-user installer with working toasts in one command after
  `swift package bundle`; the zip remains for people who want a portable folder.
- Unsigned builds still meet SmartScreen; the fix is a certificate in the repository's
  secrets, and the script already signs when given one.
- A dependent that wants a per-machine or MSIX install writes its own; this script is
  deliberately per-user only.
