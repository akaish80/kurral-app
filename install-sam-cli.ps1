# Install AWS SAM CLI on Windows
Write-Host "Installing AWS SAM CLI..." -ForegroundColor Cyan

# Check if Chocolatey is installed
try {
    choco --version | Out-Null
    Write-Host "Chocolatey found. Installing SAM CLI via Chocolatey..." -ForegroundColor Green
    choco install aws-sam-cli -y
} catch {
    Write-Host "Chocolatey not found. Installing via MSI..." -ForegroundColor Yellow
    
    # Download and install SAM CLI MSI
    $samUrl = "https://github.com/aws/aws-sam-cli/releases/latest/download/AWS_SAM_CLI_64_PY3.msi"
    $msiPath = "$env:TEMP\AWS_SAM_CLI_64_PY3.msi"
    
    Write-Host "Downloading SAM CLI..." -ForegroundColor Yellow
    Invoke-WebRequest -Uri $samUrl -OutFile $msiPath
    
    Write-Host "Installing SAM CLI..." -ForegroundColor Yellow
    Start-Process msiexec.exe -ArgumentList "/i", $msiPath, "/quiet" -Wait
    
    # Clean up
    Remove-Item $msiPath -Force
}

# Verify installation
Write-Host "Verifying SAM CLI installation..." -ForegroundColor Cyan
try {
    sam --version
    Write-Host "SAM CLI installed successfully!" -ForegroundColor Green
} catch {
    Write-Host "SAM CLI installation may have failed. Please check manually." -ForegroundColor Red
    Write-Host "Alternative: Install via pip - 'pip install aws-sam-cli'" -ForegroundColor Yellow
}