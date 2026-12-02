<#
.SYNOPSIS
Checks DNS, TCP 443, and HTTPS response reachability for Azure Arc endpoints.
.DESCRIPTION
DOC-008 fix for Windows PowerShell 5.1: use HttpWebRequest with redirects
disabled so that HTTP 3xx responses are not misreported as connection failures.
Any HTTP response, including 4xx/5xx, proves response reachability only;
it does not prove service health or successful authentication.
TLS certificate validation and the system proxy settings are not bypassed.
Use azcmagent check --location <region> for the agent's connectivity diagnosis.
.EXAMPLE
.\Test-ArcServersNetwork.ps1 -TimeoutSec 15 -RunAgentCheck
.LINK
https://github.com/msjpn-smecc-azure/handson-azure-arc-security-hands-on-lab/blob/dba6ed0dbd5f84218f3d2661ecff2d5637de11f9/assets/Test-ArcServersNetwork.ps1
#>
[CmdletBinding()]
param(
    [string[]]$PublicEndpoints = @(
        "aka.ms",
        "download.microsoft.com",
        "packages.microsoft.com",
        "login.windows.net",
        "login.microsoftonline.com",
        "japaneast.login.microsoft.com",
        "pas.windows.net",
        "management.azure.com",
        "guestnotificationservice.azure.com",
        "japaneast.servicebus.windows.net",
        "dc.services.visualstudio.com",
        "graph.microsoft.com",
        "www.microsoft.com",
        "dls.microsoft.com"
    ),
    [string[]]$PrivateLinkEndpoints = @(
        "gbl.his.arc.azure.com",
        "agentserviceapi.guestconfiguration.azure.com"
    ),
    [switch]$RunAgentCheck,
    [ValidateRange(1, 2147483)]
    [int]$TimeoutSec = 15
)

$ErrorActionPreference = "Stop"

function Test-TcpPort {
    param(
        [Parameter(Mandatory)]
        [string]$ComputerName,
        [Parameter(Mandatory)]
        [int]$Port,
        [Parameter(Mandatory)]
        [int]$TimeoutMilliseconds
    )

    $client = [System.Net.Sockets.TcpClient]::new()
    try {
        $asyncResult = $client.BeginConnect($ComputerName, $Port, $null, $null)
        if (-not $asyncResult.AsyncWaitHandle.WaitOne($TimeoutMilliseconds)) {
            return $false
        }

        $client.EndConnect($asyncResult)
        return $true
    }
    catch {
        return $false
    }
    finally {
        $client.Dispose()
    }
}

function Test-HttpEndpoint {
    param(
        [Parameter(Mandatory)]
        [uri]$Uri,
        [Parameter(Mandatory)]
        [ValidateRange(1, 2147483)]
        [int]$TimeoutSec
    )

    $request = [System.Net.HttpWebRequest]::Create($Uri)
    $request.Method = "HEAD"
    $request.AllowAutoRedirect = $false
    $request.Timeout = $TimeoutSec * 1000
    $request.ReadWriteTimeout = $TimeoutSec * 1000
    $response = $null

    try {
        try {
            $response = $request.GetResponse()
        }
        catch [System.Net.WebException] {
            $response = $_.Exception.Response
            if ($null -eq $response) {
                return [PSCustomObject]@{
                    StatusCode = $null
                    Detail     = "$($_.Exception.Status): $($_.Exception.Message)"
                }
            }
        }

        $statusCode = [int]$response.StatusCode
        $detail = if ($statusCode -ge 300 -and $statusCode -lt 400) {
            "Redirect response; not followed"
        }
        elseif ($statusCode -ge 400) {
            "HTTP error response; reachability only, not service health"
        }
        else {
            "HTTP response; reachability only"
        }

        return [PSCustomObject]@{
            StatusCode = $statusCode
            Detail     = $detail
        }
    }
    finally {
        if ($null -ne $response) {
            $response.Close()
        }
        $request.Abort()
    }
}

function Write-SectionTable {
    param(
        [Parameter(Mandatory)]
        [object[]]$Rows
    )

    $columns = @(
        @{ Name = "Endpoint"; Width = 42 },
        @{ Name = "DNS"; Width = 6 },
        @{ Name = "TCP443"; Width = 8 },
        @{ Name = "HTTPS"; Width = 16 },
        @{ Name = "Detail"; Width = 6 }
    )

    $dividerValues = @{
        Endpoint = "--------"
        DNS      = "---"
        TCP443   = "------"
        HTTPS    = "-----"
        Detail   = "------"
    }

    foreach ($column in $columns) {
        $valueLengths = @($Rows | ForEach-Object {
                ([string]$_.($column.Name)).Length
            })
        $contentWidth = [Math]::Max(
            $column.Name.Length,
            $dividerValues[$column.Name].Length
        )
        if ($valueLengths.Count -gt 0) {
            $contentWidth = [Math]::Max(
                $contentWidth,
                ($valueLengths | Measure-Object -Maximum).Maximum
            )
        }
        $column.Width = [Math]::Max($column.Width, $contentWidth)
    }

    $header = ($columns | ForEach-Object {
            $_.Name.PadRight($_.Width)
        }) -join " "
    Write-Host $header

    $divider = ($columns | ForEach-Object {
            $dividerValues[$_.Name].PadRight($_.Width)
        }) -join " "
    Write-Host $divider

    foreach ($row in $Rows) {
        $line = ($columns | ForEach-Object {
                ([string]$row.($_.Name)).PadRight($_.Width)
            }) -join " "
        Write-Host $line
    }
}

function Test-Endpoints {
    param(
        [Parameter(Mandatory)]
        [string]$SectionName,
        [Parameter(Mandatory)]
        [string[]]$Endpoints
    )

    Write-Host $SectionName

    $results = foreach ($hostName in $Endpoints) {
        $dnsResolved = $false
        $tcpSucceeded = $false
        $httpStatus = $null
        $detail = $null

        try {
            $dnsResolved = [bool](Resolve-DnsName -Name $hostName -ErrorAction Stop)
        }
        catch {
            $detail = "DNS: $($_.Exception.Message)"
        }

        if ($dnsResolved) {
            $tcpSucceeded = Test-TcpPort `
                -ComputerName $hostName `
                -Port 443 `
                -TimeoutMilliseconds ($TimeoutSec * 1000)

            $httpResult = Test-HttpEndpoint -Uri "https://$hostName/" -TimeoutSec $TimeoutSec
            $httpStatus = $httpResult.StatusCode
            $detail = $httpResult.Detail
            if (-not $tcpSucceeded) {
                $detail = "Direct TCP 443 failed or timed out; HTTPS: $detail"
            }
        }

        [PSCustomObject]@{
            Endpoint = $hostName
            DNS      = if ($dnsResolved) { "OK" } else { "NG" }
            TCP443   = if ($tcpSucceeded) { "OK" } else { "NG" }
            HTTPS    = if ($null -ne $httpStatus) { "OK ($httpStatus)" } else { "NG" }
            Detail   = $detail
        }
    }

    Write-SectionTable -Rows $results
    return $results
}

$overallStatus = 0
Write-Host "HTTPS OK means an HTTP response was received, not that the service is healthy."
Write-Host "HTTP redirects are not followed. Confirm Arc connectivity with azcmagent check --location <region>."
$publicResults = Test-Endpoints -SectionName "Public endpoints" -Endpoints $PublicEndpoints
Write-Host
$privateLinkResults = Test-Endpoints -SectionName "Private Link endpoints" -Endpoints $PrivateLinkEndpoints
$results = @($publicResults) + @($privateLinkResults)

if ($results.DNS -contains "NG" -or
    $results.TCP443 -contains "NG" -or
    $results.HTTPS -contains "NG") {
    $overallStatus = 1
}

if ($RunAgentCheck) {
    if (Get-Command azcmagent -ErrorAction SilentlyContinue) {
        Write-Host "`nazcmagent check" -ForegroundColor Cyan
        azcmagent check
        if ($LASTEXITCODE -ne 0) {
            $overallStatus = 1
        }
    }
    else {
        Write-Error "azcmagent was not found. Install the Connected Machine agent or omit -RunAgentCheck." `
            -ErrorAction Continue
        $overallStatus = 1
    }
}

exit $overallStatus
