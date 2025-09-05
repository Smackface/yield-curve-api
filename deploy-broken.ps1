# PowerShell script to deploy Yield Curve API to AWS Lambda
param(
    [Parameter(Mandatory=$false)]
    [string]$Profile = "default",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",
    
    [Parameter(Mandatory=$false)]
    [switch]$SkipBuild = $false
)

Write-Host "=== Yield Curve API Deployment ===" -ForegroundColor Cyan
Write-Host "AWS Profile: $Profile" -ForegroundColor Yellow
Write-Host "AWS Region: $Region" -ForegroundColor Yellow
Write-Host ""

# Check prerequisites
Write-Host "Checking prerequisites..." -ForegroundColor Green

# Check AWS CLI
try {
    $awsVersion = aws --version 2>$null
    Write-Host "✓ AWS CLI: $awsVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ AWS CLI not found. Please install AWS CLI." -ForegroundColor Red
    exit 1
}

# Check Node.js and npm
try {
    $nodeVersion = node --version 2>$null
    $npmVersion = npm --version 2>$null
    Write-Host "✓ Node.js: $nodeVersion" -ForegroundColor Green
    Write-Host "✓ npm: $npmVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Node.js/npm not found. Please install Node.js." -ForegroundColor Red
    exit 1
}

# Check Go
try {
    $goVersion = go version 2>$null
    Write-Host "✓ Go: $goVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Go not found. Please install Go." -ForegroundColor Red
    exit 1
}

# Check CDK
try {
    $cdkVersion = npx aws-cdk --version 2>$null
    Write-Host "✓ AWS CDK: $cdkVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ AWS CDK not found. Installing CDK..." -ForegroundColor Yellow
    npm install -g aws-cdk
}

Write-Host ""

# Set AWS environment
$env:AWS_PROFILE = $Profile
$env:AWS_DEFAULT_REGION = $Region

# Load environment variables from .env file and pass to CDK
if (Test-Path ".env") {
    Write-Host "Loading environment variables from .env..." -ForegroundColor Green
    Get-Content ".env" | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') {
            $key = $matches[1]
            $value = $matches[2]
            [Environment]::SetEnvironmentVariable($key, $value)
            Write-Host "  $key = ***" -ForegroundColor Gray
        }
    }
    
    # Verify critical environment variables
    if (-not $env:POLYGON_API_KEY) {
        Write-Host "Error: POLYGON_API_KEY not found in .env file!" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "Error: .env file not found. Please create .env file with POLYGON_API_KEY." -ForegroundColor Red
    exit 1
}

Write-Host ""

# Build Lambda function
if (-not $SkipBuild) {
    Write-Host "Building Lambda function..." -ForegroundColor Green
    
    # Download Go dependencies
    Write-Host "Downloading Go dependencies..." -ForegroundColor Yellow
    go mod tidy
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to download Go dependencies!" -ForegroundColor Red
        exit 1
    }
    
    # Run build script
    Write-Host "Running build script..." -ForegroundColor Yellow
    .\build-lambda.ps1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Lambda build failed!" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "Skipping Lambda build (using existing function.zip)..." -ForegroundColor Yellow
}

Write-Host ""

# Install CDK dependencies and deploy
Write-Host "Installing CDK dependencies..." -ForegroundColor Green
Push-Location infrastructure

try {
    if (-not (Test-Path "node_modules")) {
        Write-Host "Installing npm packages..." -ForegroundColor Yellow
        npm install
        if ($LASTEXITCODE -ne 0) {
            Write-Host "Failed to install npm dependencies!" -ForegroundColor Red
            exit 1
        }
    }
    
    # Build TypeScript
    Write-Host "Building TypeScript..." -ForegroundColor Yellow
    npm run build
    if ($LASTEXITCODE -ne 0) {
        Write-Host "TypeScript build failed!" -ForegroundColor Red
        exit 1
    }
    
    # Bootstrap CDK (if needed)
    Write-Host "Checking CDK bootstrap..." -ForegroundColor Yellow
    npx cdk bootstrap
    
    # Deploy stack
    Write-Host ""
    Write-Host "Deploying to AWS..." -ForegroundColor Green
    npx cdk deploy --require-approval never --outputs-file ../cdk-outputs.json
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "=== Deployment Successful! ===" -ForegroundColor Green
        
        # Parse CDK outputs to get API URLs
        if (Test-Path "../cdk-outputs.json") {
            $outputs = Get-Content "../cdk-outputs.json" | ConvertFrom-Json
            $stackOutputs = $outputs.YieldCurveStack
            
            $healthUrl = $stackOutputs.HealthCheckUrl
            $yieldCurveUrl = $stackOutputs.YieldCurveUrl
            $apiEndpoint = $stackOutputs.ApiEndpoint
            
            Write-Host ""
            Write-Host "Your API endpoints:" -ForegroundColor Cyan
            Write-Host "  API Gateway:  $apiEndpoint" -ForegroundColor White
            Write-Host "  Health Check: $healthUrl" -ForegroundColor White
            Write-Host "  Yield Curve:  $yieldCurveUrl" -ForegroundColor White
            
            # Wait and test the health endpoint
            Write-Host ""
            Write-Host "Waiting 10 seconds for Lambda to initialize..." -ForegroundColor Yellow
            Start-Sleep -Seconds 10
            
            Write-Host "Testing health endpoint..." -ForegroundColor Green
            try {
                $response = Invoke-RestMethod -Uri $healthUrl -Method Get -TimeoutSec 30
                if ($response.status -eq "ok") {
                    Write-Host "✓ Health check passed!" -ForegroundColor Green
                    Write-Host "  Status: $($response.status)" -ForegroundColor White
                    Write-Host "  Message: $($response.message)" -ForegroundColor White
                } else {
                    Write-Host "⚠ Health check returned unexpected response:" -ForegroundColor Yellow
                    Write-Host ($response | ConvertTo-Json) -ForegroundColor White
                }
            } catch {
                Write-Host "✗ Health check failed:" -ForegroundColor Red
                Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor White
                Write-Host "  You may need to wait a bit longer for the Lambda to fully initialize." -ForegroundColor Yellow
            }
            
            Write-Host ""
            Write-Host "Test commands:" -ForegroundColor Cyan
            Write-Host "  curl $healthUrl" -ForegroundColor White
            Write-Host "  curl $yieldCurveUrl" -ForegroundColor White
        } else {
            Write-Host "Warning: Could not parse CDK outputs for automatic testing." -ForegroundColor Yellow
        }
    } else {
        Write-Host ""
        Write-Host "Deployment failed!" -ForegroundColor Red
        exit 1
    }
    
} finally {
    Pop-Location
}

Write-Host ""
Write-Host "Deployment completed!" -ForegroundColor Green