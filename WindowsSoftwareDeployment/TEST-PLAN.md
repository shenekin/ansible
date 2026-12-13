# Test Plan

Perform these tests on disposable Windows 10/11 and Windows Server 2022/2025
test machines before production use. Use approved test packages only.

## 1. Configuration smoke test

From the project directory, run:

```powershell
.\tests\Test-DeploymentConfiguration.ps1
```

Expected: `Configuration smoke test passed.` The test also confirms that all
checked-in sample packages remain disabled and duplicate IDs are rejected.

## 2. Safe default run

Run the entry point with the unmodified sample manifest:

```powershell
.\scripts\Install-Main.ps1
```

Expected: no downloads or installations; a warning states that no packages
are enabled; a log, transcript, and successful JSON report are created.

## 3. Manifest validation

In a disposable copy of the project, enable one test entry at a time and
exercise invalid inputs:

| Change | Expected result |
| --- | --- |
| Non-HTTPS URL | Validation failure before download. |
| Missing or malformed SHA-256 | Validation failure before download. |
| Missing signer while Authenticode is required for EXE/MSI | Validation failure before download. |
| Unsupported package or detection type | Validation failure before download. |
| Duplicate software ID | Validation failure before download. |
| ZIP package without `InstallDirectory` | Validation failure before download. |

## 4. Download and integrity

Using an approved test package and correct digest, verify successful download
and SHA-256 validation. Then use an intentionally incorrect digest in the
disposable test configuration.

Expected: the correct package passes. The incorrect digest is rejected before
the installer starts, and the package result is `Failed`.

Also test a temporary network failure or invalid host. Confirm that the
configured number of download attempts is honored and an explicit error
appears in the deployment log.

## 5. Signature verification

For EXE/MSI, test a valid package signed by the configured publisher and a
package with an invalid/missing or mismatched signature.

Expected: only a valid signature whose signer subject matches the configured
text passes when signature verification is enabled. Confirm ZIP packages use
SHA-256 verification without requiring an embedded Authenticode signature.

## 6. Installation and detection

Test silent installation, detection, timeout, and exit-code handling with a
package approved for the test environment.

Expected:

- A pre-installed package matching the detection rule is skipped as
  `AlreadyInstalled`.
- A successful EXE/MSI install followed by successful detection is `Installed`.
- A configured non-success exit code or failed post-install detection is
  `Failed`.
- Exit code 3010 is accepted when listed in `SuccessExitCodes` and sets
  `RebootRequired`; the computer is not restarted.
- A ZIP package is extracted to its configured directory and no archive file
  is executed.
- An installation exceeding its timeout is reported as failed.

## 7. Reporting and error policy

Confirm each run creates a readable UTF-8 text log, transcript, and JSON
report. Verify that package records include status, timestamps, exit code, and
message. Cause one package to fail with `ContinueOnError` set to both `true`
and `false`.

Expected: with `true`, later packages are attempted; with `false`, processing
stops after the first failed package. The process returns 1 if any package
failed and 0 if all enabled packages succeeded or were already installed.

## 8. Compatibility

Run the smoke test and safe default run under Windows PowerShell 5.1 and
PowerShell 7+. Record OS version, PowerShell version, test package version, and
report outcome for each environment.
