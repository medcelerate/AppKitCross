# ADR-0057: Windows CI builds on C: (the ReFS rename failure)

Date: 2026-12-02. Status: accepted.

## Context

On 2026-12-01 most Windows CI jobs failed at the first link (`[1/1] Compiling plugin
AppBundle`) with `lld-link: error: not supported`, on VMs that differed from green ones in
nothing the log shows except the machine. LLVM renames each output into place with
`FileRenameInfoEx` and POSIX semantics and falls back only on `ERROR_INVALID_PARAMETER`;
ReFS answers `ERROR_NOT_SUPPORTED` (swiftlang/swift#88961, git-for-windows/git#5515,
Cocoanetics/SwiftBash#124). On the failing VMs links under `%TEMP%` on C: worked and the
first link into the D: workspace did not. A probe of 46 VMs the next day found only NTFS
and no failures, so the bad VMs come and go (details in `docs/ci-windows-runner.md`).

## Decision

- Both Windows jobs copy the checkout from `D:\a\AppKitCross\AppKitCross` to
  `C:\a\AppKitCross` (robocopy) right after checkout and run every later step there. The
  system volume is NTFS by Windows' own requirement. `-j 1` and the rest of the jobs are
  unchanged.
- `tools/windows/posix-rename-probe.ps1` performs LLVM's rename in a directory and reports
  the file system and Win32 result. Each Windows job runs it on D: and C: as its second
  step, without failing the job.

Rejected:

- Moving TEMP: it is already on C:, and the failing VMs linked there successfully.
- `--scratch-path` on C: alone: the bundle plugin writes into `<package>/.build/bundle`
  and `Examples/Dependent` has its own `.build`, so part of the build would stay on D:.
- A retry: the failure is per VM and deterministic, so a retry in the same job fails again.

## Consequences

- About 10 s per Windows job for the copy; artifact paths are absolute (`C:/a/AppKitCross/…`).
- The fix could not be proven on a ReFS VM: none appeared after 2026-12-01. It rests on the
  failing jobs' own evidence (C: linked, D: did not). If the error returns, the probe line
  in the job log says which volume refused the rename.
- Remove the copy once LLVM also falls back on `ERROR_NOT_SUPPORTED` and the toolchain
  in CI carries it.
