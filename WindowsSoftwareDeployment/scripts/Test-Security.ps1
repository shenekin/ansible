function Test-SoftwarePackageSecurity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Software,

        [Parameter(Mandatory = $true)]
        [string]$PackagePath,

        [Parameter(Mandatory = $true)]
        [bool]$RequireAuthenticodeSignature
    )

    if (-not (Test-Path -LiteralPath $PackagePath -PathType Leaf)) {
        throw "Package file does not exist: $PackagePath"
    }

    $actualHash = (Get-FileHash -LiteralPath $PackagePath -Algorithm SHA256 -ErrorAction Stop).Hash
    if ($actualHash -ne ([string]$Software.Sha256).ToUpperInvariant()) {
        throw "SHA-256 mismatch for '$($Software.DisplayName)'. Expected $($Software.Sha256); received $actualHash."
    }

    if ($RequireAuthenticodeSignature -and $Software.PackageType -ne 'ZIP') {
        if ([string]::IsNullOrWhiteSpace([string]$Software.ExpectedSignerSubject)) {
            throw "ExpectedSignerSubject is required when Authenticode verification is enabled for '$($Software.Id)'."
        }

        $signature = Get-AuthenticodeSignature -LiteralPath $PackagePath -ErrorAction Stop
        if ($signature.Status -ne [System.Management.Automation.SignatureStatus]::Valid) {
            throw "Authenticode signature for '$($Software.DisplayName)' is not valid (status: $($signature.Status))."
        }
        if ($signature.SignerCertificate.Subject -notlike ('*' + [string]$Software.ExpectedSignerSubject + '*')) {
            throw "Signer subject for '$($Software.DisplayName)' does not match the configured expected publisher."
        }
    }
}
