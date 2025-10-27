# Simple AWS CLI deployment script for Kurall App
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

Write-Host "Deploying Kurall App using AWS CLI" -ForegroundColor Cyan
Write-Host "Environment: $Environment" -ForegroundColor Yellow
Write-Host "Region: $Region" -ForegroundColor Yellow

# Check AWS credentials
try {
    $identity = aws sts get-caller-identity 2>$null | ConvertFrom-Json
    Write-Host "AWS Identity: $($identity.Arn)" -ForegroundColor Green
} catch {
    Write-Host "AWS credentials not configured. Run 'aws configure'" -ForegroundColor Red
    exit 1
}

# Set variables
$StackName = "kurall-app-$Environment"

Write-Host "Deploying CloudFormation stack..." -ForegroundColor Cyan

# Deploy CloudFormation stack using the template file
try {
    aws cloudformation deploy --template-file cloudformation-template.json --stack-name $StackName --parameter-overrides Environment=$Environment --region $Region --capabilities CAPABILITY_IAM

    if ($LASTEXITCODE -eq 0) {
        Write-Host "CloudFormation stack deployed successfully" -ForegroundColor Green
    } else {
        Write-Host "CloudFormation deployment failed" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "CloudFormation deployment error" -ForegroundColor Red
    exit 1
}

# Get stack outputs
Write-Host "Stack Outputs:" -ForegroundColor Cyan
try {
    $outputs = aws cloudformation describe-stacks --stack-name $StackName --region $Region --query "Stacks[0].Outputs" | ConvertFrom-Json
    foreach ($output in $outputs) {
        Write-Host "$($output.OutputKey): $($output.OutputValue)" -ForegroundColor Green
    }
} catch {
    Write-Host "Could not retrieve stack outputs" -ForegroundColor Yellow
}

Write-Host "Basic infrastructure deployed!" -ForegroundColor Green
Write-Host "DynamoDB tables created:" -ForegroundColor White
Write-Host "- thirukurral_data_$Environment" -ForegroundColor White
Write-Host "- adikaram_master_$Environment" -ForegroundColor White
Write-Host "- paal_table_$Environment" -ForegroundColor White
