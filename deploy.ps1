# PowerShell deployment script for Kurall App
# Usage: .\deploy.ps1 [environment] [region]
# Example: .\deploy.ps1 dev us-east-1

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",
    
    [Parameter(Mandatory=$false)]
    [switch]$SkipBuild,
    
    [Parameter(Mandatory=$false)]
    [switch]$Guided
)

# Colors for output
$ErrorColor = "Red"
$SuccessColor = "Green" 
$InfoColor = "Cyan"
$WarningColor = "Yellow"

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Color
}

function Check-Prerequisites {
    Write-ColorOutput "🔍 Checking prerequisites..." $InfoColor
    
    # Check if AWS CLI is installed
    try {
        $awsVersion = aws --version 2>$null
        Write-ColorOutput "✅ AWS CLI: $awsVersion" $SuccessColor
    } catch {
        Write-ColorOutput "❌ AWS CLI is not installed or not in PATH" $ErrorColor
        exit 1
    }
    
    # Check if SAM CLI is installed
    try {
        $samVersion = sam --version 2>$null
        Write-ColorOutput "✅ SAM CLI: $samVersion" $SuccessColor
    } catch {
        Write-ColorOutput "❌ SAM CLI is not installed or not in PATH" $ErrorColor
        Write-ColorOutput "Please install SAM CLI: https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/serverless-sam-cli-install.html" $WarningColor
        exit 1
    }
    
    # Check if Node.js is installed
    try {
        $nodeVersion = node --version 2>$null
        Write-ColorOutput "✅ Node.js: $nodeVersion" $SuccessColor
    } catch {
        Write-ColorOutput "❌ Node.js is not installed or not in PATH" $ErrorColor
        exit 1
    }
    
    # Check AWS credentials
    try {
        $awsIdentity = aws sts get-caller-identity 2>$null | ConvertFrom-Json
        Write-ColorOutput "✅ AWS Identity: $($awsIdentity.Arn)" $SuccessColor
    } catch {
        Write-ColorOutput "❌ AWS credentials not configured" $ErrorColor
        Write-ColorOutput "Please configure AWS credentials using 'aws configure'" $WarningColor
        exit 1
    }
}

function Build-Application {
    if ($SkipBuild) {
        Write-ColorOutput "⏩ Skipping build step" $WarningColor
        return
    }
    
    Write-ColorOutput "🔨 Building application..." $InfoColor
    
    # Install dependencies
    Write-ColorOutput "📦 Installing dependencies..." $InfoColor
    npm install
    if ($LASTEXITCODE -ne 0) {
        Write-ColorOutput "❌ Failed to install dependencies" $ErrorColor
        exit 1
    }
    
    # Run tests
    Write-ColorOutput "🧪 Running tests..." $InfoColor
    npm test
    if ($LASTEXITCODE -ne 0) {
        Write-ColorOutput "❌ Tests failed" $ErrorColor
        exit 1
    }
    
    # Build TypeScript
    Write-ColorOutput "🏗️ Compiling TypeScript..." $InfoColor
    npm run build
    if ($LASTEXITCODE -ne 0) {
        Write-ColorOutput "❌ TypeScript compilation failed" $ErrorColor
        exit 1
    }
    
    # Build SAM application
    Write-ColorOutput "📦 Building SAM application..." $InfoColor
    sam build
    if ($LASTEXITCODE -ne 0) {
        Write-ColorOutput "❌ SAM build failed" $ErrorColor
        exit 1
    }
    
    Write-ColorOutput "✅ Build completed successfully" $SuccessColor
}

function Deploy-Application {
    Write-ColorOutput "🚀 Deploying to AWS ($Environment environment)..." $InfoColor
    
    if ($Guided) {
        Write-ColorOutput "📋 Running guided deployment..." $InfoColor
        sam deploy --guided --config-env $Environment
    } else {
        Write-ColorOutput "🚀 Deploying with saved configuration..." $InfoColor
        sam deploy --config-env $Environment
    }
    
    if ($LASTEXITCODE -ne 0) {
        Write-ColorOutput "❌ Deployment failed" $ErrorColor
        exit 1
    }
    
    Write-ColorOutput "✅ Deployment completed successfully" $SuccessColor
}

function Show-Outputs {
    Write-ColorOutput "📋 Getting stack outputs..." $InfoColor
    
    $stackName = "kurall-app-$Environment"
    try {
        $outputs = aws cloudformation describe-stacks --stack-name $stackName --region $Region --query "Stacks[0].Outputs" 2>$null | ConvertFrom-Json
        
        Write-ColorOutput "`n🎯 Deployment Outputs:" $InfoColor
        Write-ColorOutput "=" * 50 $InfoColor
        
        foreach ($output in $outputs) {
            Write-ColorOutput "$($output.OutputKey): $($output.OutputValue)" $SuccessColor
        }
        
        Write-ColorOutput "=" * 50 $InfoColor
    } catch {
        Write-ColorOutput "⚠️ Could not retrieve stack outputs" $WarningColor
    }
}

# Main execution
Write-ColorOutput "`n🚀 Kurall App Deployment Script" $InfoColor
Write-ColorOutput "Environment: $Environment" $InfoColor
Write-ColorOutput "Region: $Region" $InfoColor
Write-ColorOutput "=" * 50 $InfoColor

Check-Prerequisites
Build-Application
Deploy-Application
Show-Outputs

Write-ColorOutput "`n🎉 Deployment process completed!" $SuccessColor
Write-ColorOutput "You can now test your API using the endpoint shown above." $InfoColor