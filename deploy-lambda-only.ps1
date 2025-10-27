# Deploy only Lambda functions (assumes infrastructure exists)
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

Write-Host "Deploying Lambda functions for environment: $Environment" -ForegroundColor Cyan

# Build first
Write-Host "Building project..." -ForegroundColor Yellow
npm run build

# Get table names from existing CloudFormation stack
$stackName = "kurall-app-$Environment"
Write-Host "Getting table names from stack: $stackName" -ForegroundColor Yellow

try {
    $outputs = aws cloudformation describe-stacks --stack-name $stackName --region $Region --query "Stacks[0].Outputs" --output json | ConvertFrom-Json
    $thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralTableName"}).OutputValue
    $adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramTableName"}).OutputValue
    $paalTable = ($outputs | Where-Object {$_.OutputKey -eq "PaalTableName"}).OutputValue

    Write-Host "Table names:" -ForegroundColor Green
    Write-Host "  Thirukurral: $thirukurralTable" -ForegroundColor White
    Write-Host "  Adikaram: $adikaramTable" -ForegroundColor White
    Write-Host "  Paal: $paalTable" -ForegroundColor White
} catch {
    Write-Host "Could not get table names from CloudFormation stack" -ForegroundColor Red
    Write-Host "Make sure infrastructure is deployed first: npm run deploy:aws-cli:$Environment" -ForegroundColor Yellow
    exit 1
}

# Create deployment package
Write-Host "Creating deployment package..." -ForegroundColor Yellow
$zipFile = "lambda-deployment.zip"
if (Test-Path $zipFile) {
    Remove-Item $zipFile -Force
}

# Create temp directory and package
$tempDir = "temp-package"
if (Test-Path $tempDir) {
    Remove-Item $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Path $tempDir | Out-Null

Copy-Item -Path "dist\*" -Destination $tempDir -Recurse
Copy-Item -Path "package.json" -Destination $tempDir
Copy-Item -Path "node_modules" -Destination $tempDir -Recurse

# Create zip
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path $tempDir), (Resolve-Path ".\$zipFile"))
Remove-Item $tempDir -Recurse -Force

Write-Host "Created: $zipFile" -ForegroundColor Green

# Ensure IAM role exists
$roleName = "kurall-app-lambda-role-$Environment"
$roleArn = "arn:aws:iam::461661633622:role/$roleName"

$roleExists = $false
aws iam get-role --role-name $roleName 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) {
    $roleExists = $true
    Write-Host "IAM role exists: $roleName" -ForegroundColor Green
}

if (-not $roleExists) {
    Write-Host "Creating IAM role: $roleName" -ForegroundColor Yellow
    
    $trustPolicy = '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
    Set-Content -Path "trust-policy.json" -Value $trustPolicy
    
    aws iam create-role --role-name $roleName --assume-role-policy-document file://trust-policy.json
    aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
    aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/AmazonDynamoDBFullAccess"
    
    Remove-Item "trust-policy.json" -Force
    Write-Host "Waiting for role propagation..." -ForegroundColor Yellow
    Start-Sleep -Seconds 10
}

# Lambda functions to deploy
$functions = @(
    @{Name="getAllItemsFunction"; Handler="dist/handlers/get-all-items.getAllItemsHandler"},
    @{Name="getByIdFunction"; Handler="dist/handlers/get-by-id.getByIdHandler"},
    @{Name="putItemFunction"; Handler="dist/handlers/putItem.putItemHandler"}
)

# Deploy functions
foreach ($func in $functions) {
    $functionName = "kurall-app-$Environment-$($func.Name)"
    Write-Host "Deploying: $functionName" -ForegroundColor Cyan
    
    # Check if function exists
    aws lambda get-function --function-name $functionName --region $Region 2>$null | Out-Null
    $functionExists = ($LASTEXITCODE -eq 0)
    
    if ($functionExists) {
        Write-Host "  Updating existing function..." -ForegroundColor Yellow
        aws lambda update-function-code --function-name $functionName --zip-file "fileb://$zipFile" --region $Region
        aws lambda update-function-configuration --function-name $functionName --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable}" --region $Region
    } else {
        Write-Host "  Creating new function..." -ForegroundColor Yellow
        aws lambda create-function --function-name $functionName --runtime "nodejs22.x" --role $roleArn --handler $($func.Handler) --zip-file "fileb://$zipFile" --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable}" --region $Region --timeout 30 --memory-size 128
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  ✓ Success" -ForegroundColor Green
    } else {
        Write-Host "  ✗ Failed" -ForegroundColor Red
    }
}

# Cleanup
Remove-Item $zipFile -Force

Write-Host "Lambda deployment completed!" -ForegroundColor Green