# Configuration

Edit `settings.json` for deployment-wide behavior and `software-list.json` to
select and configure packages. All four sample entries are deliberately
disabled. Do not enable an entry until its exact official download URL, release
version, SHA-256 digest, publisher, installer arguments, and detection rule
have been reviewed and approved.

## Settings

| Property | Meaning |
| --- | --- |
| `LogDirectory` | Directory for plain-text deployment logs, relative to the project root unless absolute. |
| `DownloadDirectory` | Directory for downloaded installers and archives. |
| `ReportDirectory` | Directory for timestamped JSON result reports. |
| `RequestTimeoutSeconds` | Per-request download timeout. |
| `DownloadRetryCount` | Total download attempts, including the first attempt. |
| `RetryDelaySeconds` | Delay between failed download attempts. |
| `RequireAdministrator` | Stop before deployment if the current process is not elevated. |
| `RequireAuthenticodeSignature` | Require a valid Authenticode signature and matching expected signer for EXE/MSI packages. ZIP packages are validated by SHA-256 only. |
| `ContinueOnError` | Continue to later enabled packages after a package fails. |

## Software entry

Each entry must have a unique `Id`. `PackageType` is `EXE`, `MSI`, or `ZIP`.
All package URLs must use HTTPS. Set `Sha256` to the approved 64-character
hexadecimal SHA-256 digest. If signature verification is enabled, set
`ExpectedSignerSubject` to a distinctive part of the signing certificate's
subject; a signature must be valid and the subject must contain that text.

`InstallerArguments` is an array of individual arguments passed to EXE
installers or `msiexec.exe`. Use MSI arguments such as `/qn` and `/norestart`;
the framework supplies `/i`, the package path, and logging options itself.
ZIP packages are extracted to `InstallDirectory`; they are not executed.
Archive contents must be reviewed before deployment.

`Detection` supports:

- `File`: `Path` must name an installed file. Optionally set `ExpectedValue`
  to the exact file version string.
- `Registry`: `Path` is a PowerShell registry provider path; `Name` is the
  value name, and `ExpectedValue` is optional. If omitted, key existence is
  sufficient.

The provided detection rules are examples only and may need to be updated for
the selected package architecture, installation scope, and release.

## Security notes

- Obtain package URLs and expected digests from reviewed official release
  channels. Do not copy a digest from an untrusted mirror.
- Hash checking detects content mismatch; it does not establish that the
  approved hash itself came from a trusted source.
- Authenticode checks cover EXE/MSI packages when enabled. The signer check
  matches the configured subject text; use a distinctive, reviewed value.
- Run only on systems for which you have administrative authorization. Test
  package arguments and detection rules on a disposable test machine first.
