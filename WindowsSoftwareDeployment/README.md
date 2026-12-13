# Windows Software Deployment

PowerShell automation for installing approved Windows software packages on a
single Windows computer. The project supports Windows 10/11 and Windows Server
2022/2025 with Windows PowerShell 5.1 or PowerShell 7+.

The sample software entries are disabled and intentionally have no download
URLs or package hashes. Review and approve each package's official source,
version, SHA-256 digest, publisher, installer options, and detection rule before
enabling it.

## Features

- Downloads EXE, MSI, or ZIP packages from HTTPS URLs, with configurable retry
  and timeout settings.
- Verifies the configured SHA-256 digest before installation.
- Optionally requires a valid Authenticode signature and a matching signer
  subject for EXE/MSI packages. ZIP files are hash-checked only.
- Runs EXE/MSI installers silently using configured arguments. ZIP packages
  are extracted to a configured directory and are never executed.
- Checks installation state using a file or registry detection rule.
- Writes plain-text logs, a PowerShell transcript, and a per-package JSON
  result report.
- Recognizes exit code 3010 as successful installation requiring a reboot;
  this project does not restart the computer.

## Quick start

1. Copy or extract this project to `C:\SoftwareDeployment`.
2. Review [config/README.md](config/README.md) and edit
   `config\software-list.json`. For each approved package, configure the
   official HTTPS URL, release version, SHA-256 digest, signer subject (when
   required), silent arguments, timeout, and accurate detection rule. Set
   `Enabled` to `true` only after review.
3. Open PowerShell as Administrator and run:

   ```powershell
   Set-Location C:\SoftwareDeployment
   Set-ExecutionPolicy -Scope Process Bypass -Force
   .\scripts\Install-Main.ps1
   ```

   Alternatively, pass explicit configuration paths:

   ```powershell
   .\scripts\Install-Main.ps1 -SettingsPath .\config\settings.json `
       -SoftwareListPath .\config\software-list.json
   ```

4. Review the files under `logs\` and `reports\`. The process returns exit code
   `0` when no package fails and `1` when at least one package fails.

## Output

The project creates these directories on the first run:

```text
logs\
  deployment-<timestamp>.log
  transcript-<timestamp>.txt
  <package-id>-msi.log
downloads\
  <package-id>.exe|msi|zip
reports\
  installation-report-<timestamp>.json
```

Downloaded packages are retained for review and reuse. Protect the project
directory and reports according to your organization's security policies.

## Validate configuration

The included smoke test checks the committed configuration and confirms that
sample packages remain disabled. Run it before deployment:

```powershell
.\tests\Test-DeploymentConfiguration.ps1
```

See [IMPLEMENTATION-GUIDE.md](IMPLEMENTATION-GUIDE.md) for deployment details
and [TEST-PLAN.md](TEST-PLAN.md) for the recommended test procedure.

## Limitations

This is a single-machine deployment tool. It does not uninstall software,
perform version-aware upgrades, roll back changes, restart the computer, or
guarantee recovery from a failed installer. A package that returns 3010 is
reported as requiring a reboot; rebooting remains an operator decision. ZIP
archives are extracted but not executed. Validate all settings and packages
on representative test systems before production use.
