function Get-SoftwarePackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Software,

        [Parameter(Mandatory = $true)]
        [string]$DestinationDirectory,

        [Parameter(Mandatory = $true)]
        [int]$TimeoutSeconds,

        [Parameter(Mandatory = $true)]
        [int]$RetryCount,

        [Parameter(Mandatory = $true)]
        [int]$RetryDelaySeconds,

        [string]$LogPath
    )

    $uri = $null
    if (-not [Uri]::TryCreate([string]$Software.DownloadUrl, [UriKind]::Absolute, [ref]$uri) -or
        $uri.Scheme -ne 'https') {
        throw "Software '$($Software.Id)' must have an absolute HTTPS DownloadUrl."
    }

    if (-not (Test-Path -LiteralPath $DestinationDirectory -PathType Container)) {
        New-Item -ItemType Directory -Path $DestinationDirectory -Force -ErrorAction Stop | Out-Null
    }

    $extension = switch ([string]$Software.PackageType) {
        'MSI' { '.msi' }
        'ZIP' { '.zip' }
        'EXE' { '.exe' }
        default { throw "Unsupported package type '$($Software.PackageType)' for '$($Software.Id)'." }
    }
    $destinationPath = Join-Path $DestinationDirectory ($Software.Id + $extension)

    for ($attempt = 1; $attempt -le $RetryCount; $attempt++) {
        $temporaryPath = $destinationPath + '.partial'
        try {
            Write-DeploymentLog -Message "Downloading $($Software.DisplayName), attempt $attempt of $RetryCount." -LogPath $LogPath
            if (Test-Path -LiteralPath $temporaryPath) {
                Remove-Item -LiteralPath $temporaryPath -Force -ErrorAction Stop
            }

            $request = @{
                Uri         = $uri
                OutFile     = $temporaryPath
                TimeoutSec  = $TimeoutSeconds
                ErrorAction = 'Stop'
            }
            if ($PSVersionTable.PSVersion.Major -le 5) {
                $request.UseBasicParsing = $true
            }
            Invoke-WebRequest @request

            if (-not (Test-Path -LiteralPath $temporaryPath -PathType Leaf) -or
                (Get-Item -LiteralPath $temporaryPath).Length -le 0) {
                throw "Download of '$($Software.DisplayName)' produced an empty file."
            }
            Move-Item -LiteralPath $temporaryPath -Destination $destinationPath -Force -ErrorAction Stop
            return $destinationPath
        }
        catch {
            if (Test-Path -LiteralPath $temporaryPath) {
                Remove-Item -LiteralPath $temporaryPath -Force -ErrorAction SilentlyContinue
            }
            Write-DeploymentLog -Message "Download attempt $attempt failed for $($Software.DisplayName): $($_.Exception.Message)" -Level WARN -LogPath $LogPath
            if ($attempt -eq $RetryCount) {
                throw
            }
            Start-Sleep -Seconds $RetryDelaySeconds
        }
    }
}
