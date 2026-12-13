function Install-SoftwarePackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Software,

        [Parameter(Mandatory = $true)]
        [string]$PackagePath,

        [Parameter(Mandatory = $true)]
        [string]$ProjectRoot,

        [Parameter(Mandatory = $true)]
        [int]$TimeoutSeconds,

        [string]$LogPath
    )

    switch ([string]$Software.PackageType) {
        'ZIP' {
            if ([string]::IsNullOrWhiteSpace([string]$Software.InstallDirectory)) {
                throw "InstallDirectory is required for ZIP package '$($Software.Id)'."
            }
            $destination = [string]$Software.InstallDirectory
            if (-not [IO.Path]::IsPathRooted($destination)) {
                $destination = Join-Path $ProjectRoot $destination
            }
            if (-not (Test-Path -LiteralPath $destination -PathType Container)) {
                New-Item -ItemType Directory -Path $destination -Force -ErrorAction Stop | Out-Null
            }
            Write-DeploymentLog -Message "Extracting $($Software.DisplayName) to $destination." -LogPath $LogPath
            Expand-Archive -LiteralPath $PackagePath -DestinationPath $destination -Force -ErrorAction Stop
            return 0
        }
        'EXE' {
            $executable = $PackagePath
            $arguments = @($Software.InstallerArguments)
        }
        'MSI' {
            $executable = Join-Path $env:SystemRoot 'System32\msiexec.exe'
            $msiLog = Join-Path (Split-Path -Parent $LogPath) ($Software.Id + '-msi.log')
            $arguments = @('/i', ('"{0}"' -f $PackagePath)) + @($Software.InstallerArguments) + @('/L*v', ('"{0}"' -f $msiLog))
        }
        default {
            throw "Unsupported package type '$($Software.PackageType)' for '$($Software.Id)'."
        }
    }

    Write-DeploymentLog -Message "Starting silent installation of $($Software.DisplayName)." -LogPath $LogPath
    $process = Start-Process -FilePath $executable -ArgumentList $arguments -PassThru -ErrorAction Stop
    $timeoutMilliseconds = [Math]::Min(([long]$TimeoutSeconds * 1000), [int]::MaxValue)
    if (-not $process.WaitForExit([int]$timeoutMilliseconds)) {
        Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
        throw "Installation of '$($Software.DisplayName)' exceeded its $TimeoutSeconds-second timeout."
    }

    $process.Refresh()
    $exitCode = $process.ExitCode
    Write-DeploymentLog -Message "Installer for $($Software.DisplayName) exited with code $exitCode." -LogPath $LogPath
    return $exitCode
}
