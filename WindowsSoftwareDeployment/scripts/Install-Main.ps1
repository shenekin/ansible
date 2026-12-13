[CmdletBinding()]
param(
    [string]$SettingsPath,
    [string]$SoftwareListPath
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$scriptRoot = Join-Path $projectRoot 'scripts'
foreach ($scriptName in @(
        'Write-Log.ps1',
        'Download-Software.ps1',
        'Test-Security.ps1',
        'Test-Software.ps1',
        'Install-Software.ps1',
        'Validate-Configuration.ps1'
    )) {
    . (Join-Path $scriptRoot $scriptName)
}

if (-not $SettingsPath) {
    $SettingsPath = Join-Path $projectRoot 'config\settings.json'
}
if (-not $SoftwareListPath) {
    $SoftwareListPath = Join-Path $projectRoot 'config\software-list.json'
}
foreach ($configPath in @($SettingsPath, $SoftwareListPath)) {
    if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
        throw "Required configuration file was not found: $configPath"
    }
}

$settings = Get-Content -LiteralPath $SettingsPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
$parsedSoftwareList = Get-Content -LiteralPath $SoftwareListPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
$softwareList = @($parsedSoftwareList)
Assert-DeploymentConfiguration -Settings $settings -SoftwareList $softwareList

if ($settings.RequireAdministrator) {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'This deployment must be run from an elevated Administrator PowerShell session.'
    }
}

function Resolve-ProjectDirectory {
    param([string]$ConfiguredPath)
    if ([IO.Path]::IsPathRooted($ConfiguredPath)) {
        return $ConfiguredPath
    }
    return (Join-Path $projectRoot $ConfiguredPath)
}

$logDirectory = Resolve-ProjectDirectory -ConfiguredPath $settings.LogDirectory
$downloadDirectory = Resolve-ProjectDirectory -ConfiguredPath $settings.DownloadDirectory
$reportDirectory = Resolve-ProjectDirectory -ConfiguredPath $settings.ReportDirectory
foreach ($directory in @($logDirectory, $downloadDirectory, $reportDirectory)) {
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
        New-Item -ItemType Directory -Path $directory -Force -ErrorAction Stop | Out-Null
    }
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$logPath = Join-Path $logDirectory "deployment-$timestamp.log"
$reportPath = Join-Path $reportDirectory "installation-report-$timestamp.json"
$transcriptPath = Join-Path $logDirectory "transcript-$timestamp.txt"
$transcriptStarted = $false
$results = New-Object System.Collections.Generic.List[object]
$deploymentFailed = $false

try {
    Start-Transcript -LiteralPath $transcriptPath -ErrorAction Stop | Out-Null
    $transcriptStarted = $true
    Write-DeploymentLog -Message "Deployment started. PowerShell $($PSVersionTable.PSVersion)." -LogPath $logPath

    $enabledSoftware = @($softwareList | Where-Object { $_.Enabled })
    if ($enabledSoftware.Count -eq 0) {
        Write-DeploymentLog -Message 'No software entries are enabled; no packages will be installed.' -Level WARN -LogPath $logPath
    }

    foreach ($software in $enabledSoftware) {
        $startedAt = Get-Date
        $status = 'Failed'
        $message = ''
        $exitCode = $null
        $rebootRequired = $false

        try {
            if (Test-SoftwareInstalled -Software $software) {
                $status = 'AlreadyInstalled'
                $message = 'The configured detection rule reports that the software is already installed.'
                Write-DeploymentLog -Message "$($software.DisplayName) is already installed; skipping." -LogPath $logPath
            }
            else {
                $packagePath = Get-SoftwarePackage -Software $software `
                    -DestinationDirectory $downloadDirectory `
                    -TimeoutSeconds ([int]$settings.RequestTimeoutSeconds) `
                    -RetryCount ([int]$settings.DownloadRetryCount) `
                    -RetryDelaySeconds ([int]$settings.RetryDelaySeconds) `
                    -LogPath $logPath

                Test-SoftwarePackageSecurity -Software $software `
                    -PackagePath $packagePath `
                    -RequireAuthenticodeSignature ([bool]$settings.RequireAuthenticodeSignature)

                $exitCode = Install-SoftwarePackage -Software $software `
                    -PackagePath $packagePath `
                    -ProjectRoot $projectRoot `
                    -TimeoutSeconds ([int]$software.InstallTimeoutSeconds) `
                    -LogPath $logPath

                $successExitCodes = @($software.SuccessExitCodes | ForEach-Object { [int]$_ })
                if ($successExitCodes -notcontains [int]$exitCode) {
                    throw "Installer returned unexpected exit code $exitCode."
                }
                if ([int]$exitCode -eq 3010) {
                    $rebootRequired = $true
                }
                if (-not (Test-SoftwareInstalled -Software $software)) {
                    throw "Installer completed, but the configured detection rule did not find $($software.DisplayName)."
                }
                $status = 'Installed'
                $message = 'Installation and post-install detection succeeded.'
            }
        }
        catch {
            $message = $_.Exception.Message
            $deploymentFailed = $true
            Write-DeploymentLog -Message "$($software.DisplayName) failed: $message" -Level ERROR -LogPath $logPath
        }

        $results.Add([pscustomobject]@{
            Id             = $software.Id
            DisplayName    = $software.DisplayName
            Version        = $software.Version
            Status         = $status
            ExitCode       = $exitCode
            RebootRequired = $rebootRequired
            StartedAt      = $startedAt.ToString('o')
            CompletedAt    = (Get-Date).ToString('o')
            Message        = $message
        })

        if ($status -eq 'Failed' -and -not $settings.ContinueOnError) {
            Write-DeploymentLog -Message 'Stopping because ContinueOnError is false.' -Level WARN -LogPath $logPath
            break
        }
    }
}
finally {
    if ($transcriptStarted) {
        Stop-Transcript | Out-Null
    }

    $report = [pscustomobject]@{
        SchemaVersion = '1.0'
        ComputerName  = $env:COMPUTERNAME
        StartedAt     = $timestamp
        CompletedAt   = (Get-Date).ToString('o')
        PowerShell    = $PSVersionTable.PSVersion.ToString()
        OverallStatus = if ($deploymentFailed) { 'Failed' } else { 'Succeeded' }
        RebootRequired = [bool](@($results | Where-Object { $_.RebootRequired }).Count -gt 0)
        Results       = @($results.ToArray())
    }
    $report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $reportPath -Encoding UTF8 -ErrorAction Stop
    Write-DeploymentLog -Message "Deployment report written to $reportPath." -LogPath $logPath
}

if ($deploymentFailed) {
    exit 1
}
exit 0
