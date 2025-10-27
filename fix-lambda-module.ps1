# Completely rebuild and redeploy Lambda function to fix module issue
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "prod"
)

Write-Host "Fixing Lambda module loading issue for: $Environment" -ForegroundColor Cyan

# Clean build
Write-Host "1. Clean building..." -ForegroundColor Yellow
npm run clean
npm run build

# Verify built files
Write-Host "2. Verifying built files..." -ForegroundColor Yellow
if (-not (Test-Path "dist\handlers\putItem.js")) {
    Write-Host "ERROR: putItem.js not found!" -ForegroundColor Red
    exit 1
}

$content = Get-Content "dist\handlers\putItem.js" -Raw
if ($content -match "exports\.putItemHandler") {
    Write-Host "✅ putItemHandler export found" -ForegroundColor Green
} else {
    Write-Host "❌ putItemHandler export not found" -ForegroundColor Red
    exit 1
}

# Create a minimal deployment package
Write-Host "3. Creating minimal deployment package..." -ForegroundColor Yellow
$packageDir = "lambda-minimal"
if (Test-Path $packageDir) { Remove-Item $packageDir -Recurse -Force }
New-Item -ItemType Directory -Path $packageDir | Out-Null

# Copy only essential files
Copy-Item -Path "dist" -Destination $packageDir -Recurse
Copy-Item -Path "package.json" -Destination $packageDir

# Copy only production node_modules
Write-Host "4. Installing production dependencies..." -ForegroundColor Yellow
Push-Location $packageDir
npm install --only=production
Pop-Location

# Create zip package
Write-Host "5. Creating deployment package..." -ForegroundColor Yellow
$zipFile = "lambda-minimal.zip"
if (Test-Path $zipFile) { Remove-Item $zipFile -Force }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$source = Resolve-Path $packageDir
$destination = Join-Path (Get-Location) $zipFile
[System.IO.Compression.ZipFile]::CreateFromDirectory($source, $destination)

# Clean up temp directory
Remove-Item $packageDir -Recurse -Force

Write-Host "6. Package created: $zipFile" -ForegroundColor Green

# Delete and recreate the function to ensure clean state
$functionName = "kurall-app-$Environment-putItemFunction"
Write-Host "7. Recreating function: $functionName" -ForegroundColor Yellow

# Get table names
$stackName = "kurall-app-$Environment"
$outputs = aws cloudformation describe-stacks --stack-name $stackName --region us-east-1 --query "Stacks[0].Outputs" --output json | ConvertFrom-Json
$thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralTableName"}).OutputValue
$adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramTableName"}).OutputValue

# Delete existing function
Write-Host "Deleting existing function..." -ForegroundColor Yellow
try {
    aws lambda delete-function --function-name $functionName --region us-east-1 2>$null
    Write-Host "Function deleted" -ForegroundColor Green
    Start-Sleep -Seconds 5
} catch {
    Write-Host "Function deletion skipped (may not exist)" -ForegroundColor Yellow
}

# Recreate function with clean configuration
Write-Host "Creating function with correct handler..." -ForegroundColor Yellow
$roleArn = "arn:aws:iam::461661633622:role/kurall-app-lambda-role-$Environment"

aws lambda create-function `
    --function-name $functionName `
    --runtime "nodejs20.x" `
    --role $roleArn `
    --handler "dist/handlers/putItem.putItemHandler" `
    --zip-file "fileb://$zipFile" `
    --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable}" `
    --region us-east-1 `
    --timeout 30 `
    --memory-size 128 `
    --description "Recreated to fix module loading issue"

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Function recreated successfully!" -ForegroundColor Green
} else {
    Write-Host "❌ Function creation failed" -ForegroundColor Red
}

# Clean up
Remove-Item $zipFile -Force

Write-Host "8. Function recreation completed!" -ForegroundColor Green
Write-Host "Test the function to verify the fix." -ForegroundColor Yellow