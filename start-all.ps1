[CmdletBinding()]
param(
    [ValidateRange(0.1, 86400)]
    [double]$PollIntervalSeconds = 5
)

$ErrorActionPreference = 'Stop'

$RepositoryRoot = $PSScriptRoot
$LocalServicesPath = Join-Path $RepositoryRoot '.local-services'
$Service2Path = Join-Path $LocalServicesPath 'service-2'
$Service3Path = Join-Path $LocalServicesPath 'service-3'
$Service2RepositoryUrl = 'https://github.com/laratbz/m321_basic_project.git'
$Service3RepositoryUrl = 'https://github.com/rahelhueppi/m321-basic-setup.git'

function Test-RequiredCommand {
    param([Parameter(Mandatory = $true)][string]$Name)
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Resolve-PythonCommand {
    $candidates = @(
        @{ Name = 'python'; PrefixArguments = @() },
        @{ Name = 'python3'; PrefixArguments = @() },
        @{ Name = 'py'; PrefixArguments = @('-3') }
    )

    foreach ($candidate in $candidates) {
        $command = Get-Command $candidate.Name -ErrorAction SilentlyContinue
        if ($null -eq $command) { continue }

        try {
            $versionArguments = @($candidate.PrefixArguments) + @('--version')
            $versionOutput = & $command.Source @versionArguments 2>&1
            if ($LASTEXITCODE -eq 0 -and "$versionOutput" -match 'Python 3\.') {
                return [pscustomobject]@{
                    FilePath = $command.Source
                    PrefixArguments = @($candidate.PrefixArguments)
                }
            }
        }
        catch {
            continue
        }
    }

    return $null
}

function Ensure-Repository {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string]$Path
    )

    if (Test-Path -LiteralPath $Path) {
        if (-not (Test-Path -LiteralPath (Join-Path $Path '.git'))) {
            throw "Target path exists but is not a Git repository: $Path"
        }

        Write-Host "Updating $Path ..."
        & git -C $Path pull --ff-only
        if ($LASTEXITCODE -ne 0) { throw "git pull failed for $Path" }
        return
    }

    $parentPath = Split-Path -Parent $Path
    New-Item -ItemType Directory -Path $parentPath -Force | Out-Null
    Write-Host "Cloning $Url ..."
    & git clone $Url $Path
    if ($LASTEXITCODE -ne 0) { throw "git clone failed for $Url" }
}

function ConvertTo-SingleQuotedPowerShellLiteral {
    param([Parameter(Mandatory = $true)][string]$Value)
    return "'" + $Value.Replace("'", "''") + "'"
}

function ConvertTo-EncodedPowerShellCommand {
    param([Parameter(Mandatory = $true)][string]$Command)
    return [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command))
}

function Start-ServiceWindow {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string]$Command
    )

    $titleLiteral = ConvertTo-SingleQuotedPowerShellLiteral $Title
    $windowCommand = "`$Host.UI.RawUI.WindowTitle = $titleLiteral; $Command"
    $encodedCommand = ConvertTo-EncodedPowerShellCommand $windowCommand
    Start-Process -FilePath 'powershell.exe' -ArgumentList @(
        '-NoExit',
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-EncodedCommand', $encodedCommand
    )
}

function Invoke-StartAllServices {
    foreach ($requiredCommand in @('git', 'node', 'npm')) {
        if (-not (Test-RequiredCommand -Name $requiredCommand)) {
            throw "Required command '$requiredCommand' was not found. Install it and try again."
        }
    }

    $pythonCommand = Resolve-PythonCommand
    if ($null -eq $pythonCommand) {
        throw 'Python 3 was not found. Install Python 3, reopen PowerShell, and run start-all.ps1 again.'
    }

    Ensure-Repository -Url $Service2RepositoryUrl -Path $Service2Path
    Ensure-Repository -Url $Service3RepositoryUrl -Path $Service3Path

    Write-Host 'Installing Service 3 dependencies ...'
    & npm install --prefix $Service3Path
    if ($LASTEXITCODE -ne 0) { throw 'npm install failed for Service 3' }

    $rootLiteral = ConvertTo-SingleQuotedPowerShellLiteral $RepositoryRoot
    $service2Literal = ConvertTo-SingleQuotedPowerShellLiteral $Service2Path
    $service3Literal = ConvertTo-SingleQuotedPowerShellLiteral $Service3Path
    $pythonLiteral = ConvertTo-SingleQuotedPowerShellLiteral $pythonCommand.FilePath
    $pythonArguments = ($pythonCommand.PrefixArguments | ForEach-Object {
        ConvertTo-SingleQuotedPowerShellLiteral $_
    }) -join ' '

    $service1Command = @"
`$env:PORT='8081'; `$env:SERVICE_2_URL='http://localhost:8082'; `$env:SERVICE_3_URL='http://localhost:8083'; `$env:POLL_INTERVAL_SECONDS='$PollIntervalSeconds'; Set-Location -LiteralPath $rootLiteral; node service.js
"@.Trim()
    $service2Command = @"
`$env:PORT='8082'; `$env:SERVICE_1_URL='http://localhost:8081'; `$env:SERVICE_3_URL='http://localhost:8083'; `$env:POLL_INTERVAL_SECONDS='$PollIntervalSeconds'; Set-Location -LiteralPath $service2Literal; & $pythonLiteral $pythonArguments app.py
"@.Trim()
    $service3Command = @"
`$env:PORT='8083'; `$env:SERVICE_1_URL='http://localhost:8081'; `$env:SERVICE_2_URL='http://localhost:8082'; `$env:POLL_INTERVAL_SECONDS='$PollIntervalSeconds'; Set-Location -LiteralPath $service3Literal; npm start
"@.Trim()

    Start-ServiceWindow -Title 'M321 Service 1' -Command $service1Command
    Start-ServiceWindow -Title 'M321 Service 2' -Command $service2Command
    Start-ServiceWindow -Title 'M321 Service 3' -Command $service3Command

    Write-Host 'All service windows were started. Waiting before endpoint test ...'
    Start-Sleep -Seconds 3
    & (Join-Path $RepositoryRoot 'test-all.ps1')
    if ($LASTEXITCODE -ne 0) {
        Write-Warning 'At least one service did not pass the initial endpoint test. Check the three service windows.'
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        Invoke-StartAllServices
    }
    catch {
        Write-Host "[ERROR] $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}
