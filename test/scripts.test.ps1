$ErrorActionPreference = 'Stop'

$script:Passed = 0
$script:Failed = 0

function Assert-Equal {
    param($Expected, $Actual, [string]$Message)
    if ($Expected -ne $Actual) {
        throw "$Message (expected '$Expected', got '$Actual')"
    }
}

function Invoke-Test {
    param([string]$Name, [scriptblock]$Test)
    try {
        & $Test
        $script:Passed++
        Write-Host "PASS $Name" -ForegroundColor Green
    }
    catch {
        $script:Failed++
        Write-Host "FAIL $Name - $($_.Exception.Message)" -ForegroundColor Red
    }
}

$repositoryRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $repositoryRoot 'test-all.ps1')
. (Join-Path $repositoryRoot 'start-all.ps1')

Invoke-Test 'Hello endpoint accepts HTTP 200 with exact Hello body' {
    $result = Test-HelloEndpoint -Name 'Test Service' -Url 'http://test/hello' -RequestInvoker {
        param($Url, $TimeoutSeconds)
        [pscustomobject]@{ StatusCode = 200; Content = 'Hello' }
    }
    Assert-Equal $true $result.Success 'Expected endpoint result to succeed'
}

Invoke-Test 'Hello endpoint rejects a different body' {
    $result = Test-HelloEndpoint -Name 'Test Service' -Url 'http://test/hello' -RequestInvoker {
        param($Url, $TimeoutSeconds)
        [pscustomobject]@{ StatusCode = 200; Content = 'Wrong' }
    }
    Assert-Equal $false $result.Success 'Expected endpoint result to fail'
}

Invoke-Test 'Hello endpoint converts connection errors into a failed result' {
    $result = Test-HelloEndpoint -Name 'Test Service' -Url 'http://test/hello' -RequestInvoker {
        throw 'connection refused'
    }
    Assert-Equal $false $result.Success 'Expected endpoint result to fail'
    if ($result.Message -notmatch 'connection refused') {
        throw 'Expected useful connection error message'
    }
}

Invoke-Test 'Required command detection finds Node.js' {
    Assert-Equal $true (Test-RequiredCommand -Name 'node') 'Expected Node.js to be detected'
}

Invoke-Test 'Python resolver reports missing Python in current environment' {
    Assert-Equal $null (Resolve-PythonCommand) 'Expected no Python command in current environment'
}

Invoke-Test 'Repository configuration uses agreed URLs and local paths' {
    Assert-Equal 'https://github.com/laratbz/m321_basic_project.git' $Service2RepositoryUrl 'Unexpected Service 2 URL'
    Assert-Equal 'https://github.com/rahelhueppi/m321-basic-setup.git' $Service3RepositoryUrl 'Unexpected Service 3 URL'
    Assert-Equal (Join-Path $repositoryRoot '.local-services\service-2') $Service2Path 'Unexpected Service 2 path'
    Assert-Equal (Join-Path $repositoryRoot '.local-services\service-3') $Service3Path 'Unexpected Service 3 path'
}

Invoke-Test 'Window command encoding preserves paths and environment assignments' {
    $command = "`$env:PORT='8081'; Set-Location -LiteralPath 'C:\Path With Spaces'; node service.js"
    $encoded = ConvertTo-EncodedPowerShellCommand -Command $command
    $decoded = [Text.Encoding]::Unicode.GetString([Convert]::FromBase64String($encoded))
    Assert-Equal $command $decoded 'Encoded PowerShell command changed its content'
}

Invoke-Test 'Existing non-Git target directory is never overwritten' {
    $temporaryRoot = Join-Path ([IO.Path]::GetTempPath()) ("m321-runner-test-" + [Guid]::NewGuid())
    New-Item -ItemType Directory -Path $temporaryRoot | Out-Null
    try {
        $threw = $false
        try {
            Ensure-Repository -Url 'https://example.invalid/repo.git' -Path $temporaryRoot
        }
        catch {
            $threw = $true
        }
        Assert-Equal $true $threw 'Expected existing non-Git directory to be rejected'
    }
    finally {
        Remove-Item -LiteralPath $temporaryRoot -Recurse -Force
    }
}

Write-Host "Tests: $script:Passed passed, $script:Failed failed"
if ($script:Failed -gt 0) {
    exit 1
}
