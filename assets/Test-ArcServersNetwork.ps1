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

function Write-SectionTable {
    param(
        [Parameter(Mandatory)]
        [object[]]$Rows
    )

    $columns = @(
        @{ Name = "Endpoint"; Width = 42 },
        @{ Name = "DNS"; Width = 6 },
        @{ Name = "TCP443"; Width = 8 },
        @{ Name = "HTTPS"; Width = 16 }
    )

    $dividerValues = @{
        Endpoint = "--------"
        DNS      = "---"
        TCP443   = "------"
        HTTPS    = "-----"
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

        try {
            $dnsResolved = [bool](Resolve-DnsName -Name $hostName -ErrorAction Stop)
        }
        catch {
            $dnsResolved = $false
        }

        if ($dnsResolved) {
            $tcpSucceeded = Test-TcpPort `
                -ComputerName $hostName `
                -Port 443 `
                -TimeoutMilliseconds ($TimeoutSec * 1000)

            try {
                $response = Invoke-WebRequest `
                    -Uri "https://$hostName/" `
                    -Method Head `
                    -MaximumRedirection 0 `
                    -TimeoutSec $TimeoutSec `
                    -UseBasicParsing `
                    -ErrorAction Stop
                $httpStatus = [int]$response.StatusCode
            }
            catch {
                if ($_.Exception.Response) {
                    $httpStatus = [int]$_.Exception.Response.StatusCode
                }
            }
        }

        [PSCustomObject]@{
            Endpoint = $hostName
            DNS      = if ($dnsResolved) { "OK" } else { "NG" }
            TCP443   = if ($tcpSucceeded) { "OK" } else { "NG" }
            HTTPS    = if ($null -ne $httpStatus) { "OK ($httpStatus)" } else { "NG" }
        }
    }

    Write-SectionTable -Rows $results
    return $results
}

$overallStatus = 0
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
    }
    else {
        Write-Error "azcmagent was not found. Install the Connected Machine agent or omit -RunAgentCheck." `
            -ErrorAction Continue
        $overallStatus = 1
    }
}

exit $overallStatus
