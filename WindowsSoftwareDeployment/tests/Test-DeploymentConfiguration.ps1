[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $projectRoot 'scripts\Validate-Configuration.ps1')

$settings = Get-Content -LiteralPath (Join-Path $projectRoot 'config\settings.json') -Raw | ConvertFrom-Json
$parsedSoftwareList = Get-Content -LiteralPath (Join-Path $projectRoot 'config\software-list.json') -Raw | ConvertFrom-Json
$softwareList = @($parsedSoftwareList)
Assert-DeploymentConfiguration -Settings $settings -SoftwareList $softwareList

if (@($softwareList | Where-Object { $_.Enabled }).Count -ne 0) {
    throw 'The checked-in sample software list must not enable any package.'
}

$duplicateEntries = @($softwareList[0], $softwareList[0])
$duplicateDetected = $false
try {
    Assert-DeploymentConfiguration -Settings $settings -SoftwareList $duplicateEntries
}
catch {
    $duplicateDetected = $_.Exception.Message -like "*duplicated*"
}
if (-not $duplicateDetected) {
    throw 'Configuration validation did not reject duplicate software IDs.'
}

Write-Output 'Configuration smoke test passed.'
