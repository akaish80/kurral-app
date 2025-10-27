# Deploy Lambda functions only
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

Write-Host "Deploying Lambda functions for: $Environment" -ForegroundColor Cyan

# Build project
Write-Host "Building..." -ForegroundColor Yellow
npm run build
if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed" -ForegroundColor Red
    exit 1
}

# Get table names from CloudFormation
$stackName = "kurall-app-$Environment"
Write-Host "Getting table names from: $stackName" -ForegroundColor Yellow

try {
    $outputs = aws cloudformation describe-stacks --stack-name $stackName --region $Region --query "Stacks[0].Outputs" --output json | ConvertFrom-Json
    $thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralTableName"}).OutputValue
    $adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramTableName"}).OutputValue
    $paalTable = ($outputs | Where-Object {$_.OutputKey -eq "PaalTableName"}).OutputValue
    
    Write-Host "Tables found:" -ForegroundColor Green
    Write-Host "  $thirukurralTable" -ForegroundColor White
    Write-Host "  $adikaramTable" -ForegroundColor White
    Write-Host "  $paalTable" -ForegroundColor White
} catch {
    Write-Host "Error getting table names" -ForegroundColor Red
    exit 1
}

# Create deployment package
Write-Host "Creating package..." -ForegroundColor Yellow
$zipFile = "lambda.zip"
if (Test-Path $zipFile) { Remove-Item $zipFile -Force }

$tempDir = "temp"
if (Test-Path $tempDir) { Remove-Item $tempDir -Recurse -Force }
New-Item -ItemType Directory -Path $tempDir | Out-Null

# Copy files in the correct structure for Lambda
Copy-Item -Path "dist\*" -Destination $tempDir -Recurse
Copy-Item -Path "package.json" -Destination $tempDir
Copy-Item -Path "node_modules" -Destination $tempDir -Recurse

# Create zip using PowerShell
$tempDirPath = Resolve-Path $tempDir
$zipFilePath = Join-Path (Get-Location) $zipFile
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory($tempDirPath, $zipFilePath)
Remove-Item $tempDir -Recurse -Force

if (Test-Path $zipFile) {
    Write-Host "Package created: $zipFile" -ForegroundColor Green
} else {
    Write-Host "Failed to create package" -ForegroundColor Red
    exit 1
}

# IAM role
$roleName = "kurall-app-lambda-role-$Environment"
$roleArn = "arn:aws:iam::461661633622:role/$roleName"

aws iam get-role --role-name $roleName 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Creating IAM role..." -ForegroundColor Yellow
    
    $trustPolicy = '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}'
    Set-Content -Path "trust.json" -Value $trustPolicy
    
    aws iam create-role --role-name $roleName --assume-role-policy-document file://trust.json
    aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
    aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/AmazonDynamoDBFullAccess"
    
    Remove-Item "trust.json" -Force
    Start-Sleep -Seconds 10
}

# Deploy functions
$functions = @(
    "getAllItemsFunction",
    "getByIdFunction", 
    "putItemFunction"
)

$handlers = @(
    "dist/handlers/get-all-items.getAllItemsHandler",
    "dist/handlers/get-by-id.getByIdHandler",
    "dist/handlers/putItem.putItemHandler"
)

for ($i = 0; $i -lt $functions.Length; $i++) {
    $functionName = "kurall-app-$Environment-$($functions[$i])"
    $handler = $handlers[$i]
    
    Write-Host "Deploying: $functionName" -ForegroundColor Cyan
    
    aws lambda get-function --function-name $functionName --region $Region 2>$null | Out-Null
    $exists = ($LASTEXITCODE -eq 0)
    
    if ($exists) {
        Write-Host "  Updating..." -ForegroundColor Yellow
        aws lambda update-function-code --function-name $functionName --zip-file "fileb://$zipFile" --region $Region
    aws lambda update-function-configuration --function-name $functionName --runtime "nodejs20.x" --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable,PAAL_TABLE=$paalTable}" --region $Region
    } else {
        Write-Host "  Creating..." -ForegroundColor Yellow
    aws lambda create-function --function-name $functionName --runtime "nodejs20.x" --role $roleArn --handler $handler --zip-file "fileb://$zipFile" --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable,PAAL_TABLE=$paalTable}" --region $Region --timeout 30 --memory-size 128
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  Success" -ForegroundColor Green
    } else {
        Write-Host "  Failed" -ForegroundColor Red
    }
}

Remove-Item $zipFile -Force
Write-Host "Deployment completed" -ForegroundColor Green