[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$Profile = "default",

    [Parameter(Mandatory = $false)]
    [string]$Region = "us-east-1",

    [Parameter(Mandatory = $false)]
    [switch]$SkipBuild = $false
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Write-Host "=== Yield Curve API Deployment ==="
Write-Host "AWS Profile: $Profile"
Write-Host "AWS Region: $Region"
Write-Host ""

function Test-HealthEndpoint {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url
    )

    Write-Host "Testing health endpoint..."
    try {
        $response = Invoke-RestMethod -Uri $Url -Method Get -TimeoutSec 30
        if ($null -ne $response -and $response.status -eq "ok") {
            Write-Host "Health check passed."
            if ($response.PSObject.Properties.Name -contains "status")  { Write-Host ("  Status:  {0}"  -f $response.status) }
            if ($response.PSObject.Properties.Name -contains "message") { Write-Host ("  Message: {0}" -f $response.message) }
        } else {
            Write-Host "Health check returned an unexpected response:"
            try { $response | ConvertTo-Json -Depth 5 | Write-Host } catch { Write-Host ($response | Out-String) }
        }
    } catch {
        Write-Host "Health check failed:"
        Write-Host ("  Error: {0}" -f $_.Exception.Message)
        Write-Host "  The Lambda may still be initializing."
    }
}

Write-Host "Checking prerequisites..."

# AWS CLI (aws --version often writes to stderr; capture both)
try {
    $awsVersion = (& aws --version) 2>&1
    if (-not $awsVersion) { throw "AWS CLI not found in PATH." }
    Write-Host ("OK AWS CLI: {0}" -f $awsVersion)
} catch {
    Write-Host "AWS CLI not found. Please install the AWS CLI."
    exit 1
}

# Node and npm
try {
    $nodeVersion = (& node --version) 2>&1
    $npmVersion  = (& npm --version) 2>&1
    Write-Host ("OK Node.js: {0}" -f $nodeVersion)
    Write-Host ("OK npm:     {0}" -f $npmVersion)
} catch {
    Write-Host "Node.js and npm are required. Please install Node.js."
    exit 1
}

# Go
try {
    $goVersion = (& go version) 2>&1
    Write-Host ("OK Go: {0}" -f $goVersion)
} catch {
    Write-Host "Go not found. Please install Go."
    exit 1
}

# CDK (prefer npx cdk; installing globally only if needed)
$cdkOk = $false
try {
    $cdkVersion = (& npx cdk --version) 2>&1
    if ($LASTEXITCODE -eq 0 -and $cdkVersion) {
        $cdkOk = $true
        Write-Host ("OK AWS CDK: {0}" -f $cdkVersion)
    }
} catch { }

if (-not $cdkOk) {
    Write-Host "AWS CDK not found via npx. Installing aws-cdk locally..."
    try {
        (& npm install aws-cdk --save-dev) | Out-Null
        $cdkVersion = (& npx cdk --version) 2>&1
        Write-Host ("OK AWS CDK: {0}" -f $cdkVersion)
    } catch {
        Write-Host "Failed to install AWS CDK."
        exit 1
    }
}

Write-Host ""

# AWS env
$env:AWS_PROFILE = $Profile
$env:AWS_DEFAULT_REGION = $Region

# .env loader (ASCII safe)
if (Test-Path ".env") {
    Write-Host "Loading environment variables from .env..."
    foreach ($line in Get-Content ".env") {
        if ($line -match '^\s*#') { continue }
        if ($line -match '^\s*$') { continue }
        if ($line -match '^([^=]+)=(.*)$') {
            $key   = $matches[1].Trim()
            $value = $matches[2]
            [Environment]::SetEnvironmentVariable($key, $value, "Process")
            Write-Host ("  {0} = ***" -f $key)
        }
    }
    if (-not $env:POLYGON_API_KEY) {
        Write-Host "Error: POLYGON_API_KEY not found in .env."
        exit 1
    }
} else {
    Write-Host "Error: .env file not found. Create one with POLYGON_API_KEY."
    exit 1
}

Write-Host ""

# Build Lambda (optional)
if (-not $SkipBuild) {
    Write-Host "Building Lambda function..."
    try {
        Write-Host "Downloading Go dependencies..."
        & go mod tidy
        if ($LASTEXITCODE -ne 0) { throw "go mod tidy failed." }

        Write-Host "Running build script..."
        & .\build-lambda.ps1
        if ($LASTEXITCODE -ne 0) { throw "Lambda build failed." }
    } catch {
        Write-Host $_.Exception.Message
        exit 1
    }
} else {
    Write-Host "Skipping Lambda build (using existing function.zip)..."
}

Write-Host ""

# CDK deploy
Write-Host "Installing CDK dependencies..."
$infrastructurePushed = $false
try {
    Push-Location infrastructure
    $infrastructurePushed = $true

    if (-not (Test-Path "package.json")) {
        throw "infrastructure/package.json not found. Are you in the right project structure?"
    }

    if (-not (Test-Path "node_modules")) {
        Write-Host "Installing npm packages..."
        & npm install
        if ($LASTEXITCODE -ne 0) { throw "npm install failed." }
    }

    Write-Host "Building TypeScript..."
    & npm run build
    if ($LASTEXITCODE -ne 0) { throw "TypeScript build failed." }

    Write-Host "Checking CDK bootstrap..."
    & npx cdk bootstrap
    # Do not fail on bootstrap being already done; CDK handles it.

    Write-Host ""
    Write-Host "Deploying to AWS..."
    & npx cdk deploy --require-approval never --outputs-file ../cdk-outputs.json
    if ($LASTEXITCODE -ne 0) { throw "CDK deploy failed." }

    Write-Host ""
    Write-Host "=== Deployment Successful! ==="

    # Read outputs
    $outputsPath = Join-Path (Split-Path -Parent (Get-Location)) "cdk-outputs.json"
    if (-not (Test-Path $outputsPath)) {
        # fallback: relative as originally written
        $outputsPath = "../cdk-outputs.json"
    }

    if (Test-Path $outputsPath) {
        $raw = Get-Content $outputsPath -Raw
        $outputs = $raw | ConvertFrom-Json

        # Try common stack name key
        $stackOutputs = $null
        foreach ($k in $outputs.PSObject.Properties.Name) {
            if ($k -match "YieldCurveStack") { $stackOutputs = $outputs.$k; break }
        }
        if (-not $stackOutputs) {
            # If only one stack, take it
            if ($outputs.PSObject.Properties.Count -eq 1) {
                $stackOutputs = $outputs.($outputs.PSObject.Properties[0].Name)
            }
        }

        if ($stackOutputs) {
            $healthUrl    = $stackOutputs.HealthCheckUrl
            $yieldCurveUrl = $stackOutputs.YieldCurveUrl
            $apiEndpoint  = $stackOutputs.ApiEndpoint

            Write-Host ""
            Write-Host "Your API endpoints:"
            if ($apiEndpoint)   { Write-Host ("  API Gateway:  {0}" -f $apiEndpoint) }
            if ($healthUrl)     { Write-Host ("  Health Check: {0}" -f $healthUrl) }
            if ($yieldCurveUrl) { Write-Host ("  Yield Curve:  {0}" -f $yieldCurveUrl) }

            if ($healthUrl) {
                Write-Host ""
                Write-Host "Waiting 10 seconds for Lambda to initialize..."
                Start-Sleep -Seconds 10

                Test-HealthEndpoint -Url $healthUrl

                Write-Host ""
                Write-Host "Test commands:"
                Write-Host ("  curl {0}" -f $healthUrl)
                if ($yieldCurveUrl) { Write-Host ("  curl {0}" -f $yieldCurveUrl) }
            }
        } else {
            Write-Host "Warning: Could not find expected stack outputs in cdk-outputs.json."
        }
    } else {
        Write-Host "Warning: cdk-outputs.json not found. Skipping automatic endpoint tests."
    }
}
catch {
    Write-Host ""
    Write-Host "Deployment failed."
    Write-Host ("Error: {0}" -f $_.Exception.Message)
    exit 1
}
finally {
    if ($infrastructurePushed) { Pop-Location }
}

Write-Host ""
Write-Host "Deployment completed."
