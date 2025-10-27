# Simple Lambda deployment script
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

Write-Host "Simple Lambda deployment for Environment: $Environment" -ForegroundColor Cyan

# Check if functions exist and create them
$functions = @("getAllItemsFunction", "getByIdFunction", "putItemFunction")
$stackName = "kurall-app-$Environment"

# Get table names from existing stack
Write-Host "Getting table names from CloudFormation stack..." -ForegroundColor Yellow
$outputs = aws cloudformation describe-stacks --stack-name $stackName --region $Region --query "Stacks[0].Outputs" | ConvertFrom-Json
$thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralTableName"}).OutputValue
$adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramTableName"}).OutputValue
$paalTable = ($outputs | Where-Object {$_.OutputKey -eq "PaalTableName"}).OutputValue

Write-Host "Tables found: $thirukurralTable, $adikaramTable, $paalTable" -ForegroundColor Green

# Check each function
foreach ($funcName in $functions) {
    $fullFunctionName = "kurall-app-$Environment-$funcName"
    Write-Host "Checking function: $fullFunctionName" -ForegroundColor Cyan
    
    aws lambda get-function --function-name $fullFunctionName --region $Region 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  Function exists" -ForegroundColor Green
    } else {
        Write-Host "  Function does not exist" -ForegroundColor Red
    }
}

Write-Host "Use SAM CLI for complete deployment or create functions manually in AWS Console" -ForegroundColor Yellow