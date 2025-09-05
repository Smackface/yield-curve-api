# Quick deployment script - runs both build and deploy
param(
    [Parameter(Mandatory=$false)]
    [string]$Profile = "default",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

Write-Host "=== Quick Deploy: Yield Curve API ===" -ForegroundColor Cyan
Write-Host ""

# Step 1: Build Lambda
Write-Host "Step 1: Building Lambda function..." -ForegroundColor Green
.\build-lambda.ps1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed! Stopping deployment." -ForegroundColor Red
    exit 1
}

Write-Host ""

# Step 2: Deploy to AWS
Write-Host "Step 2: Deploying to AWS..." -ForegroundColor Green
.\deploy.ps1 -Profile $Profile -Region $Region -SkipBuild

Write-Host ""
Write-Host "=== Quick Deploy Complete! ===" -ForegroundColor Cyan