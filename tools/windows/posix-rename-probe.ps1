# Does LLVM's rename-into-place work in a directory? LLVM (FileOutputBuffer, used by
# swift-frontend and lld-link) renames its temporary output with
# SetFileInformationByHandle(FileRenameInfoEx, POSIX_SEMANTICS | REPLACE_IF_EXISTS) and
# falls back only on ERROR_INVALID_PARAMETER; ReFS answers ERROR_NOT_SUPPORTED (50), which
# lld-link reports as "not supported" (docs/ci-windows-runner.md).
#   pwsh tools/windows/posix-rename-probe.ps1 C:\some\dir D:\other\dir
param([Parameter(ValueFromRemainingArguments)][string[]]$Dirs)
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class PosixRename {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  static extern IntPtr CreateFileW(string n, uint a, uint s, IntPtr sa, uint d, uint f, IntPtr t);
  [DllImport("kernel32.dll", SetLastError=true)]
  static extern bool SetFileInformationByHandle(IntPtr h, int c, IntPtr b, uint n);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
  // Returns 0 on success, else the Win32 error.
  public static int Rename(string from, string to, int infoClass, uint flags) {
    IntPtr h = CreateFileW(from, 0x00010000 | 0x00100000, 7, IntPtr.Zero, 3, 0, IntPtr.Zero);
    if (h == new IntPtr(-1)) return Marshal.GetLastWin32Error();
    int len = to.Length * 2, size = 20 + len + 2;
    IntPtr b = Marshal.AllocHGlobal(size);
    try {
      for (int i = 0; i < size; i++) Marshal.WriteByte(b, i, 0);
      Marshal.WriteInt32(b, 0, (int)flags);
      Marshal.WriteInt32(b, 16, len);
      Marshal.Copy(to.ToCharArray(), 0, b + 20, to.Length);
      return SetFileInformationByHandle(h, infoClass, b, (uint)size) ? 0 : Marshal.GetLastWin32Error();
    } finally { Marshal.FreeHGlobal(b); CloseHandle(h); }
  }
}
"@
$bad = 0
foreach ($d in $Dirs) {
  New-Item -ItemType Directory -Force $d | Out-Null
  $full = (Resolve-Path $d).Path
  $vol = Get-Volume -DriveLetter $full[0]
  $a = Join-Path $full "probe.o.tmp"; $b = Join-Path $full "probe.o"
  Set-Content $a "x"; Set-Content $b "y"
  $ex = [PosixRename]::Rename($a, $b, 22, 3)   # FileRenameInfoEx, POSIX | REPLACE_IF_EXISTS
  if (Test-Path $a) { $plain = [PosixRename]::Rename($a, $b, 3, 1) } else { $plain = "-" }   # FileRenameInfo, replace
  Remove-Item -Force -ErrorAction SilentlyContinue $a, $b
  $line = "$full [$($vol.FileSystemType)] posix-rename=$ex plain-rename=$plain"
  Write-Host $line
  if ($ex -ne 0) { $bad++; Write-Host "::warning title=posix rename::$line" }
}
exit 0
