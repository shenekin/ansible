function Assert-DeploymentConfiguration {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Settings,

        [Parameter(Mandatory = $true)]
        [object[]]$SoftwareList
    )

    foreach ($name in @('LogDirectory', 'DownloadDirectory', 'ReportDirectory')) {
        if ([string]::IsNullOrWhiteSpace([string]$Settings.$name)) {
            throw "Setting '$name' must not be empty."
        }
    }
    foreach ($name in @('RequestTimeoutSeconds', 'DownloadRetryCount')) {
        if ([int]$Settings.$name -lt 1) {
            throw "Setting '$name' must be a positive integer."
        }
    }
    if ([int]$Settings.RetryDelaySeconds -lt 0) {
        throw "Setting 'RetryDelaySeconds' must not be negative."
    }

    $ids = @{}
    foreach ($software in $SoftwareList) {
        if ([string]::IsNullOrWhiteSpace([string]$software.Id)) {
            throw 'Every software entry must have a non-empty Id.'
        }
        if ($ids.ContainsKey([string]$software.Id)) {
            throw "Software Id '$($software.Id)' is duplicated."
        }
        $ids[[string]$software.Id] = $true

        if (-not $software.Enabled) {
            continue
        }
        if ([string]::IsNullOrWhiteSpace([string]$software.DisplayName)) {
            throw "Enabled software '$($software.Id)' must have a DisplayName."
        }
        if (@('EXE', 'MSI', 'ZIP') -notcontains [string]$software.PackageType) {
            throw "Enabled software '$($software.Id)' has unsupported PackageType '$($software.PackageType)'."
        }
        $uri = $null
        if (-not [Uri]::TryCreate([string]$software.DownloadUrl, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -ne 'https') {
            throw "Enabled software '$($software.Id)' must have an absolute HTTPS DownloadUrl."
        }
        if ([string]$software.Sha256 -notmatch '^[A-Fa-f0-9]{64}$') {
            throw "Enabled software '$($software.Id)' must have a 64-character hexadecimal SHA-256 digest."
        }
        if ([int]$software.InstallTimeoutSeconds -lt 1) {
            throw "Enabled software '$($software.Id)' must have a positive InstallTimeoutSeconds."
        }
        if ($software.PackageType -eq 'ZIP' -and [string]::IsNullOrWhiteSpace([string]$software.InstallDirectory)) {
            throw "Enabled ZIP software '$($software.Id)' must have an InstallDirectory."
        }
        if ($software.PackageType -ne 'ZIP' -and $Settings.RequireAuthenticodeSignature -and
            [string]::IsNullOrWhiteSpace([string]$software.ExpectedSignerSubject)) {
            throw "Enabled software '$($software.Id)' must have ExpectedSignerSubject while Authenticode verification is enabled."
        }
        if (@('File', 'Registry') -notcontains [string]$software.Detection.Type -or
            [string]::IsNullOrWhiteSpace([string]$software.Detection.Path)) {
            throw "Enabled software '$($software.Id)' must define a supported Detection type and non-empty Path."
        }
        if ($software.PackageType -ne 'ZIP' -and $software.InstallerArguments -isnot [System.Array]) {
            throw "Enabled software '$($software.Id)' must define InstallerArguments as a JSON array."
        }
    }
}
