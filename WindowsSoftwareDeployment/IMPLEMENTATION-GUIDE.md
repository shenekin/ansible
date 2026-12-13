# Implementation and Deployment Guide

## 1. Prerequisites

- Windows 10/11 or Windows Server 2022/2025.
- Windows PowerShell 5.1 or PowerShell 7+.
- Local Administrator rights for machine-wide software installations.
- Network access to the approved HTTPS package hosts.
- A reviewed package manifest with the correct release version, URL, digest,
  signer, installation arguments, and detection rule.

No PowerShell modules are required by the deployment scripts.

## 2. Install the project

Copy the project folder to a controlled local path, for example:

```text
C:\SoftwareDeployment
```

Do not run installers directly from an untrusted share. Restrict write access
to the project configuration and scripts so that only authorized operators
can change deployment behavior.

## 3. Configure shared settings

Edit `config\settings.json`. Paths may be absolute or relative to the project
directory. The default configuration stores downloads, logs, and reports
inside the project. Set `RequireAdministrator` to `true` for machine-wide
deployments. Keep `RequireAuthenticodeSignature` enabled where signed EXE/MSI
packages are required by policy.

## 4. Approve and configure packages

For each package:

1. Obtain the installer from a reviewed official release channel.
2. Confirm the exact version and intended machine/user installation scope.
3. Record the approved HTTPS URL and SHA-256 digest from a trusted source.
4. Identify the expected Authenticode signer for EXE/MSI installers.
5. Confirm the vendor's silent install arguments and success exit codes.
6. Configure a detection rule that is accurate for the target Windows
   architecture and installation scope.
7. Test the configuration with the package disabled, then enable it only after
   review and approval.

The manifest examples are placeholders, not verified software release
metadata. They must be reviewed and completed before use. Do not treat a
download URL or digest in an unreviewed document as trusted.

### Package types

- **EXE:** Launched directly with `InstallerArguments`.
- **MSI:** Launched through Windows Installer with `/i`, the package path, the
  configured arguments, and a verbose log in `logs\`.
- **ZIP:** SHA-256 verified and extracted into `InstallDirectory`. No files in
  the archive are executed automatically. Review archive contents and configure
  a detection path to the installed application.

### Silent arguments

Installer switches are vendor-specific. Verify the syntax for the precise
installer version. MSI arguments should normally include `/qn` and
`/norestart`; the framework handles the MSI path and verbose log parameters.
Do not put the executable path itself in `InstallerArguments`.

### Detection

Use a `File` rule to check for a file and optionally compare its exact file
version, or a `Registry` rule to check for a registry key and optionally a
named value. A detection rule that is too broad can incorrectly skip an
installation; a rule that is too narrow can report failure after a successful
install. Test the rule both before and after installing the package.

## 5. Run a deployment

Open an elevated PowerShell window:

```powershell
Set-Location C:\SoftwareDeployment
Set-ExecutionPolicy -Scope Process Bypass -Force
.\scripts\Install-Main.ps1
```

The script validates configuration before downloading. It skips packages
already detected as installed, downloads enabled packages, checks their
integrity/signature, invokes the installer or extracts the archive, and
verifies the configured detection rule.

## 6. Review results

- `logs\deployment-*.log`: high-level progress and errors.
- `logs\transcript-*.txt`: PowerShell transcript for the run.
- `logs\<package-id>-msi.log`: Windows Installer verbose output.
- `reports\installation-report-*.json`: per-package status, exit code,
  timestamps, reboot requirement, and message.

An MSI exit code of 3010 is accepted when configured in `SuccessExitCodes` and
sets `RebootRequired` in the report. The framework does not restart Windows.
Any package failure makes the overall process exit with code 1. Set
`ContinueOnError` to `false` to stop after the first failed package.

## 7. Operational security

- Use only approved package sources and secure the manifest, scripts, logs,
  and download directory with appropriate ACLs.
- Treat URLs, hashes, signer names, and installer switches as change-controlled
  deployment inputs.
- A SHA-256 match proves that downloaded bytes match the configured digest; it
  does not prove that the configured digest was obtained from a trusted source.
- Authenticode verification checks the package signature and configured signer
  text for EXE/MSI files. ZIP files rely on SHA-256 only.
- Run first on disposable or otherwise approved test machines and retain
  reports according to organizational policy.

This version does not provide a download-host allowlist, certificate pinning,
script-signing enforcement, uninstall/rollback, upgrade strategy, or automatic
recovery. These require additional design and operational controls before
enterprise-wide rollout.
