function Test-SoftwareInstalled {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Software
    )

    $detection = $Software.Detection
    switch ([string]$detection.Type) {
        'File' {
            if (-not (Test-Path -LiteralPath ([string]$detection.Path) -PathType Leaf)) {
                return $false
            }
            if ([string]::IsNullOrWhiteSpace([string]$detection.ExpectedValue)) {
                return $true
            }
            $fileVersion = (Get-Item -LiteralPath ([string]$detection.Path) -ErrorAction Stop).VersionInfo.FileVersion
            return ([string]$fileVersion -eq [string]$detection.ExpectedValue)
        }
        'Registry' {
            if (-not (Test-Path -LiteralPath ([string]$detection.Path))) {
                return $false
            }
            if ([string]::IsNullOrWhiteSpace([string]$detection.Name)) {
                return $true
            }
            try {
                $item = Get-ItemProperty -LiteralPath ([string]$detection.Path) -Name ([string]$detection.Name) -ErrorAction Stop
            }
            catch [System.Management.Automation.PSArgumentException] {
                return $false
            }
            catch [System.Management.Automation.ItemNotFoundException] {
                return $false
            }
            if ([string]::IsNullOrWhiteSpace([string]$detection.ExpectedValue)) {
                return $true
            }
            return ([string]$item.([string]$detection.Name) -eq [string]$detection.ExpectedValue)
        }
        default {
            throw "Unsupported detection type '$($detection.Type)' for '$($Software.Id)'."
        }
    }
}
