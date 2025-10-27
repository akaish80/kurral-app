# Quick Setup Script for Kurall App
# This script helps set up the development environment

param(
    [Parameter(Mandatory=$false)]
    [switch]$SkipAWSCheck
)

$ErrorActionPreference = "Stop"

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

function Check-Command {
    param(
        [string]$Command,
        [string]$Name,
        [string]$InstallUrl = ""
    )
    
    try {
        $version = & $Command --version 2>$null
        Write-ColorOutput "✅ $Name is installed: $version" "Green"
        return $true
    } catch {
        Write-ColorOutput "❌ $Name is not installed" "Red"
        if ($InstallUrl) {
            Write-ColorOutput "   Install from: $InstallUrl" "Yellow"
        }
        return $false
    }
}

Write-ColorOutput "`n🚀 Kurall App Setup Script" "Cyan"
Write-ColorOutput "=" * 50 "Cyan"

# Check prerequisites
Write-ColorOutput "`n📋 Checking Prerequisites..." "Cyan"

$nodeOk = Check-Command "node" "Node.js" "https://nodejs.org/"
$npmOk = Check-Command "npm" "NPM"
$gitOk = Check-Command "git" "Git" "https://git-scm.com/"

if (-not $SkipAWSCheck) {
    $awsOk = Check-Command "aws" "AWS CLI" "https://aws.amazon.com/cli/"
    $samOk = Check-Command "sam" "SAM CLI" "https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/serverless-sam-cli-install.html"
} else {
    $awsOk = $true
    $samOk = $true
    Write-ColorOutput "⏩ Skipping AWS tools check" "Yellow"
}

if (-not ($nodeOk -and $npmOk -and $gitOk -and $awsOk -and $samOk)) {
    Write-ColorOutput "`n❌ Please install missing prerequisites before continuing." "Red"
    exit 1
}

# Install NPM dependencies
Write-ColorOutput "`n📦 Installing NPM Dependencies..." "Cyan"
try {
    npm install
    Write-ColorOutput "✅ Dependencies installed successfully" "Green"
} catch {
    Write-ColorOutput "❌ Failed to install dependencies" "Red"
    exit 1
}

# Run tests
Write-ColorOutput "`n🧪 Running Tests..." "Cyan"
try {
    npm test
    Write-ColorOutput "✅ All tests passed" "Green"
} catch {
    Write-ColorOutput "❌ Some tests failed" "Red"
    Write-ColorOutput "Please fix test failures before deploying" "Yellow"
}

# Build application
Write-ColorOutput "`n🏗️ Building Application..." "Cyan"
try {
    npm run build
    Write-ColorOutput "✅ Build completed successfully" "Green"
} catch {
    Write-ColorOutput "❌ Build failed" "Red"
    exit 1
}

# AWS configuration check
if (-not $SkipAWSCheck) {
    Write-ColorOutput "`n🔐 Checking AWS Configuration..." "Cyan"
    try {
        $identity = aws sts get-caller-identity 2>$null | ConvertFrom-Json
        Write-ColorOutput "✅ AWS configured for: $($identity.Arn)" "Green"
        
        # Show available scripts
        Write-ColorOutput "`n🎯 Ready to Deploy!" "Green"
        Write-ColorOutput "Use these commands to deploy:" "Cyan"
        Write-ColorOutput "  .\deploy.ps1 dev       # Deploy to development" "White"
        Write-ColorOutput "  .\deploy.ps1 staging   # Deploy to staging" "White"
        Write-ColorOutput "  .\deploy.ps1 prod      # Deploy to production" "White"
        Write-ColorOutput "  npm run local:api      # Start local development server" "White"
        
    } catch {
        Write-ColorOutput "⚠️ AWS credentials not configured" "Yellow"
        Write-ColorOutput "Run 'aws configure' to set up your credentials" "Yellow"
        Write-ColorOutput "You can still run the application locally" "Cyan"
    }
}

Write-ColorOutput "`n📚 Next Steps:" "Cyan"
Write-ColorOutput "1. Configure AWS credentials: aws configure" "White"
Write-ColorOutput "2. Deploy to development: .\deploy.ps1 dev -Guided" "White"
Write-ColorOutput "3. Test locally: npm run local:api" "White"
Write-ColorOutput "4. Read DEPLOYMENT.md for detailed instructions" "White"

Write-ColorOutput "`n✨ Setup completed successfully!" "Green"