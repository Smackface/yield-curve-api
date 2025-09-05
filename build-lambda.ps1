# Build script for Go Lambda function
Write-Host "Building Go Lambda function..." -ForegroundColor Green

# Set environment variables for Linux build
$env:GOOS = "linux"
$env:GOARCH = "amd64" 
$env:CGO_ENABLED = "0"

# Build the Lambda binary
Write-Host "Compiling Go binary for Lambda..." -ForegroundColor Yellow
go build -ldflags="-s -w" -o lambda/bootstrap lambda/main.go

if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed!" -ForegroundColor Red
    exit 1
}

# Create deployment package
Write-Host "Creating deployment package..." -ForegroundColor Yellow
if (Test-Path "lambda/function.zip") {
    Remove-Item "lambda/function.zip"
}

# Create zip file with bootstrap binary
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open("lambda/function.zip", "Create")

# Add bootstrap binary to zip
$bootstrapEntry = $zip.CreateEntry("bootstrap")
$bootstrapEntry.ExternalAttributes = 0x81ed0000  # Set executable permissions
$bootstrapStream = $bootstrapEntry.Open()
$bootstrapBytes = [System.IO.File]::ReadAllBytes("lambda/bootstrap")
$bootstrapStream.Write($bootstrapBytes, 0, $bootstrapBytes.Length)
$bootstrapStream.Close()

$zip.Dispose()

Write-Host "Lambda function built successfully!" -ForegroundColor Green
Write-Host "Deployment package: lambda/function.zip" -ForegroundColor Cyan

# Reset environment variables
Remove-Item Env:GOOS
Remove-Item Env:GOARCH 
Remove-Item Env:CGO_ENABLED