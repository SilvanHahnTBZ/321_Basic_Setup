[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Test-HelloEndpoint {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [string]$Url,

        [int]$TimeoutSeconds = 3,

        [scriptblock]$RequestInvoker = {
            param($RequestUrl, $RequestTimeoutSeconds)
            Invoke-WebRequest -UseBasicParsing -Uri $RequestUrl -TimeoutSec $RequestTimeoutSeconds
        }
    )

    try {
        $response = & $RequestInvoker $Url $TimeoutSeconds
        $isSuccessful = $response.StatusCode -eq 200 -and $response.Content -ceq 'Hello'
        if ($isSuccessful) {
            return [pscustomobject]@{
                Name = $Name
                Success = $true
                Message = "HTTP 200: Hello"
            }
        }

        return [pscustomobject]@{
            Name = $Name
            Success = $false
            Message = "Expected HTTP 200 and body 'Hello', got HTTP $($response.StatusCode) and '$($response.Content)'"
        }
    }
    catch {
        return [pscustomobject]@{
            Name = $Name
            Success = $false
            Message = $_.Exception.Message
        }
    }
}

function Invoke-AllHelloTests {
    $targets = @(
        @{ Name = 'Service 1'; Url = 'http://localhost:8081/hello' },
        @{ Name = 'Service 2'; Url = 'http://localhost:8082/hello' },
        @{ Name = 'Service 3'; Url = 'http://localhost:8083/hello' }
    )

    $failed = $false
    foreach ($target in $targets) {
        $result = Test-HelloEndpoint -Name $target.Name -Url $target.Url
        if ($result.Success) {
            Write-Host "[OK]   $($result.Name): $($result.Message)" -ForegroundColor Green
        }
        else {
            $failed = $true
            Write-Host "[FAIL] $($result.Name): $($result.Message)" -ForegroundColor Red
        }
    }

    if ($failed) { return 1 }
    return 0
}

if ($MyInvocation.InvocationName -ne '.') {
    exit (Invoke-AllHelloTests)
}
