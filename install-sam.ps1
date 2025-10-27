# Install AWS SAM CLI on Windows
# This script will download and install SAM CLI

param(
    [Parameter(Mandatory=$false)]
    [switch]$UseChocolatey,
    
    [Parameter(Mandatory=$false)]
    [switch]$UseWinget
)

$ErrorActionPreference = "Stop"

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

Write-ColorOutput "`n🔧 AWS SAM CLI Installation Script" "Cyan"
Write-ColorOutput "=" * 50 "Cyan"

# Method 1: Using Chocolatey (if available and requested)
if ($UseChocolatey) {
    Write-ColorOutput "`n📦 Installing via Chocolatey..." "Cyan"
    try {
        choco install aws-sam-cli -y
        Write-ColorOutput "✅ SAM CLI installed successfully via Chocolatey" "Green"
        return
    } catch {
        Write-ColorOutput "❌ Chocolatey installation failed" "Red"
    }
}

# Method 2: Using Winget (if available and requested)
if ($UseWinget) {
    Write-ColorOutput "`n📦 Installing via Winget..." "Cyan"
    try {
        winget install Amazon.SAM-CLI
        Write-ColorOutput "✅ SAM CLI installed successfully via Winget" "Green"
        return
    } catch {
        Write-ColorOutput "❌ Winget installation failed" "Red"
    }
}

# Method 3: Direct download and install (default)
Write-ColorOutput "`n📥 Installing via direct download..." "Cyan"

$downloadUrl = "https://github.com/aws/aws-sam-cli/releases/latest/download/AWS_SAM_CLI_64_PY3.msi"
$tempFile = "$env:TEMP\AWS_SAM_CLI_64_PY3.msi"

try {
    Write-ColorOutput "Downloading SAM CLI installer..." "Yellow"
    Invoke-WebRequest -Uri $downloadUrl -OutFile $tempFile
    
    Write-ColorOutput "Running installer..." "Yellow"
    Start-Process -FilePath "msiexec.exe" -ArgumentList "/i", $tempFile, "/quiet", "/norestart" -Wait
    
    Write-ColorOutput "Cleaning up..." "Yellow"
    Remove-Item $tempFile -Force
    
    Write-ColorOutput "✅ SAM CLI installed successfully" "Green"
    
} catch {
    Write-ColorOutput "❌ Installation failed: $($_.Exception.Message)" "Red"
    Write-ColorOutput "`n📝 Manual Installation Instructions:" "Yellow"
    Write-ColorOutput "1. Go to: https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/serverless-sam-cli-install-windows.html" "White"
    Write-ColorOutput "2. Download the MSI installer" "White"
    Write-ColorOutput "3. Run the installer as Administrator" "White"
    exit 1
}

# Verify installation
Write-ColorOutput "`n🔍 Verifying installation..." "Cyan"
try {
    # Refresh PATH for current session
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    
    $samVersion = sam --version 2>$null
    Write-ColorOutput "✅ SAM CLI is working: $samVersion" "Green"
    
    Write-ColorOutput "`n🎉 Installation completed successfully!" "Green"
    Write-ColorOutput "You may need to restart your PowerShell session or computer for PATH changes to take effect." "Yellow"
    
} catch {
    Write-ColorOutput "⚠️ Installation completed but SAM CLI not found in PATH" "Yellow"
    Write-ColorOutput "Please restart your PowerShell session or computer and try again." "Yellow"
}