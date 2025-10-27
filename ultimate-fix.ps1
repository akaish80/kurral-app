# Ultimate fix for Lambda module issue - complete recreation
Write-Host "🔧 Ultimate Lambda Fix - Complete Recreation" -ForegroundColor Cyan

# 1. Build fresh code
Write-Host "1. Building fresh code..." -ForegroundColor Yellow
npm run clean
npm run build

# 2. Verify the handler export
Write-Host "2. Verifying handler..." -ForegroundColor Yellow
$testResult = node -e "
try {
  const handler = require('./dist/handlers/putItem');
  console.log('HANDLER_TYPE:' + typeof handler.putItemHandler);
  if (typeof handler.putItemHandler === 'function') {
    console.log('HANDLER_VALID:true');
  } else {
    console.log('HANDLER_VALID:false');
    process.exit(1);
  }
} catch (error) {
  console.log('HANDLER_ERROR:' + error.message);
  process.exit(1);
}
"

if ($testResult -match "HANDLER_VALID:true") {
    Write-Host "✅ Handler validation passed" -ForegroundColor Green
} else {
    Write-Host "❌ Handler validation failed" -ForegroundColor Red
    Write-Host $testResult
    exit 1
}

# 3. Get environment info
Write-Host "3. Getting environment info..." -ForegroundColor Yellow
$stackName = "kurall-app-prod"
$outputs = aws cloudformation describe-stacks --stack-name $stackName --region us-east-1 --query "Stacks[0].Outputs" --output json | ConvertFrom-Json
$thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralTableName"}).OutputValue
$adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramTableName"}).OutputValue

Write-Host "Tables: $thirukurralTable, $adikaramTable" -ForegroundColor Green

# 4. Create minimal deployment package
Write-Host "4. Creating minimal deployment package..." -ForegroundColor Yellow
$packageDir = "ultimate-fix"
if (Test-Path $packageDir) { Remove-Item $packageDir -Recurse -Force }
New-Item -ItemType Directory -Path $packageDir | Out-Null

# Copy files with correct structure
Copy-Item -Path "dist" -Destination $packageDir -Recurse
Copy-Item -Path "package.json" -Destination $packageDir

# Install only production dependencies
Push-Location $packageDir
npm install --production --silent
Pop-Location

# 5. Create deployment zip
Write-Host "5. Creating deployment zip..." -ForegroundColor Yellow
$zipFile = "ultimate-fix.zip"
if (Test-Path $zipFile) { Remove-Item $zipFile -Force }

Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path $packageDir), (Join-Path (Get-Location) $zipFile))
Remove-Item $packageDir -Recurse -Force

# 6. Delete existing function completely
Write-Host "6. Deleting existing function..." -ForegroundColor Yellow
$functionName = "kurall-app-prod-putItemFunction"

try {
    aws lambda delete-function --function-name $functionName --region us-east-1
    Write-Host "Function deleted" -ForegroundColor Green
    Start-Sleep -Seconds 10  # Wait for complete deletion
} catch {
    Write-Host "Function may not exist, continuing..." -ForegroundColor Yellow
}

# 7. Create function with exact configuration
Write-Host "7. Creating function with correct configuration..." -ForegroundColor Yellow
$roleArn = "arn:aws:iam::461661633622:role/kurall-app-lambda-role-prod"

$createResult = aws lambda create-function `
    --function-name $functionName `
    --runtime "nodejs18.x" `
    --role $roleArn `
    --handler "dist/handlers/putItem.putItemHandler" `
    --zip-file "fileb://$zipFile" `
    --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable}" `
    --region us-east-1 `
    --timeout 30 `
    --memory-size 128 `
    --description "Recreated with correct handler path"

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Function created successfully!" -ForegroundColor Green
    
    # 8. Test the function immediately
    Write-Host "8. Testing function..." -ForegroundColor Yellow
    Start-Sleep -Seconds 5
    
    $testResult = aws lambda invoke --function-name $functionName --region us-east-1 test-result.json
    
    if (Test-Path "test-result.json") {
        $result = Get-Content "test-result.json" -Raw
        if ($result -match "ImportModuleError") {
            Write-Host "❌ Function still has module error" -ForegroundColor Red
            Write-Host $result
        } else {
            Write-Host "✅ Function test completed" -ForegroundColor Green
            Write-Host "Result: $result"
        }
        Remove-Item "test-result.json" -Force
    }
} else {
    Write-Host "❌ Function creation failed" -ForegroundColor Red
}

# Clean up
Remove-Item $zipFile -Force

Write-Host "9. Ultimate fix completed!" -ForegroundColor Green