# Simple Lambda deployment using AWS CLI
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

Write-Host "Deploying Lambda functions for environment: $Environment" -ForegroundColor Cyan

# Check AWS credentials
try {
    $identity = aws sts get-caller-identity 2>$null | ConvertFrom-Json
    Write-Host "AWS Identity: $($identity.Arn)" -ForegroundColor Green
} catch {
    Write-Host "AWS credentials not configured. Run 'aws configure'" -ForegroundColor Red
    exit 1
}

# Build the project
Write-Host "Building project..." -ForegroundColor Yellow
npm run build
if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed" -ForegroundColor Red
    exit 1
}

# Deploy infrastructure first
Write-Host "Deploying infrastructure..." -ForegroundColor Yellow
& ".\deploy-aws-cli.ps1" -Environment $Environment -Region $Region
if ($LASTEXITCODE -ne 0) {
    Write-Host "Infrastructure deployment failed" -ForegroundColor Red
    exit 1
}

# Get table names from CloudFormation stack
$stackName = "kurall-app-$Environment"
Write-Host "Getting table names from stack: $stackName" -ForegroundColor Yellow

$outputs = aws cloudformation describe-stacks --stack-name $stackName --region $Region --query "Stacks[0].Outputs" --output json | ConvertFrom-Json
$thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralTableName"}).OutputValue
$adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramTableName"}).OutputValue
$paalTable = ($outputs | Where-Object {$_.OutputKey -eq "PaalTableName"}).OutputValue
    
Write-Host "Table names:" -ForegroundColor Green
Write-Host "  Thirukurral: $thirukurralTable" -ForegroundColor White
Write-Host "  Adikaram: $adikaramTable" -ForegroundColor White
Write-Host "  Paal: $paalTable" -ForegroundColor White

# Create deployment package
Write-Host "Creating deployment package..." -ForegroundColor Yellow
$zipFile = "lambda-deployment.zip"
if (Test-Path $zipFile) {
    Remove-Item $zipFile -Force
}

# Create a temporary directory for packaging
$tempDir = "temp-package"
if (Test-Path $tempDir) {
    Remove-Item $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Path $tempDir | Out-Null

# Copy necessary files
Copy-Item -Path "dist\*" -Destination $tempDir -Recurse
Copy-Item -Path "package.json" -Destination $tempDir
Copy-Item -Path "node_modules" -Destination $tempDir -Recurse

# Create zip file
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path $tempDir), (Resolve-Path ".\$zipFile"))

Write-Host "Created deployment package: $zipFile" -ForegroundColor Green

# Clean up temp directory
Remove-Item $tempDir -Recurse -Force

# IAM Role for Lambda functions
$roleName = "kurall-app-lambda-role-$Environment"
Write-Host "Checking IAM role: $roleName" -ForegroundColor Yellow

$roleExists = $false
try {
    aws iam get-role --role-name $roleName 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $roleExists = $true
        Write-Host "IAM role exists" -ForegroundColor Green
    }
} catch {}

if (-not $roleExists) {
    Write-Host "Creating IAM role..." -ForegroundColor Yellow
    
    $trustPolicy = @"
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "lambda.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
"@
    
    Set-Content -Path "trust-policy.json" -Value $trustPolicy
    aws iam create-role --role-name $roleName --assume-role-policy-document file://trust-policy.json
    aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
    aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/AmazonDynamoDBFullAccess"
    Remove-Item "trust-policy.json" -Force
    
    Write-Host "Waiting for role to be available..." -ForegroundColor Yellow
    Start-Sleep -Seconds 15
}

# Get role ARN
$roleArn = aws iam get-role --role-name $roleName --query "Role.Arn" --output text

# Define Lambda functions
$functions = @(
    @{Name="getAllItemsFunction"; Handler="dist/handlers/get-all-items.getAllItemsHandler"},
    @{Name="getByIdFunction"; Handler="dist/handlers/get-by-id.getByIdHandler"},
    @{Name="putItemFunction"; Handler="dist/handlers/putItem.putItemHandler"}
)

# Deploy each function
foreach ($func in $functions) {
    $functionName = "kurall-app-$Environment-$($func.Name)"
    Write-Host "Processing function: $functionName" -ForegroundColor Cyan
    
    # Check if function exists
    $functionExists = $false
    aws lambda get-function --function-name $functionName --region $Region 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) {
        $functionExists = $true
    }
    
    if ($functionExists) {
        Write-Host "Updating existing function..." -ForegroundColor Yellow
        aws lambda update-function-code --function-name $functionName --zip-file "fileb://$zipFile" --region $Region
        aws lambda update-function-configuration --function-name $functionName --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable}" --region $Region
    } else {
        Write-Host "Creating new function..." -ForegroundColor Yellow
        aws lambda create-function `
            --function-name $functionName `
            --runtime "nodejs22.x" `
            --role $roleArn `
            --handler $($func.Handler) `
            --zip-file "fileb://$zipFile" `
            --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable}" `
            --region $Region `
            --timeout 30 `
            --memory-size 128
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Function $functionName deployed successfully!" -ForegroundColor Green
    } else {
        Write-Host "Failed to deploy function $functionName" -ForegroundColor Red
    }
}

# Clean up
Remove-Item $zipFile -Force

Write-Host "`nDeployment completed!" -ForegroundColor Green
Write-Host "Functions deployed:" -ForegroundColor White
foreach ($func in $functions) {
    $functionName = "kurall-app-$Environment-$($func.Name)"
    Write-Host "  - $functionName" -ForegroundColor White
}