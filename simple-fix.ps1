# Simple fix for putItem function
Write-Host "🔧 Fixing putItem function..." -ForegroundColor Cyan

# 1. Verify handler exists and works
Write-Host "1. Testing local handler..." -ForegroundColor Yellow
node -e "
const handler = require('./dist/handlers/putItem');
console.log('Handler type:', typeof handler.putItemHandler);
console.log('Handler name:', handler.putItemHandler.name);
"

# 2. Get environment info
Write-Host "2. Getting environment info..." -ForegroundColor Yellow
$stackName = "kurall-app-prod"
$outputs = aws cloudformation describe-stacks --stack-name $stackName --region us-east-1 --query "Stacks[0].Outputs" --output json | ConvertFrom-Json
$thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralTableName"}).OutputValue
$adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramTableName"}).OutputValue

Write-Host "Thirukurral Table: $thirukurralTable" -ForegroundColor Green
Write-Host "Adikaram Table: $adikaramTable" -ForegroundColor Green

# 3. Update function configuration to ensure correct handler
Write-Host "3. Updating function configuration..." -ForegroundColor Yellow
$functionName = "kurall-app-prod-putItemFunction"

aws lambda update-function-configuration `
    --function-name $functionName `
    --handler "dist/handlers/putItem.putItemHandler" `
    --runtime "nodejs18.x" `
    --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable}" `
    --region us-east-1

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Configuration updated successfully" -ForegroundColor Green
    Start-Sleep -Seconds 5
    
    # 4. Test the function
    Write-Host "4. Testing function..." -ForegroundColor Yellow
    
    $testPayload = @{
        httpMethod = "POST"
        path = "/items"
        body = '{"table":"thirukurral_data","data":{"kurral_id":9999,"adikaram_number":133,"kurral_tamil":"Test கடவுள் வாழ்த்து"}}'
    } | ConvertTo-Json
    
    $testPayload | Out-File -FilePath "test-payload.json" -Encoding UTF8
    
    $testResult = aws lambda invoke --function-name $functionName --region us-east-1 --payload file://test-payload.json test-result.json
    
    if (Test-Path "test-result.json") {
        $result = Get-Content "test-result.json" -Raw
        Write-Host "Function result:" -ForegroundColor Green
        Write-Host $result
        
        if ($result -match "ImportModuleError") {
            Write-Host "❌ Still has module error" -ForegroundColor Red
        } elseif ($result -match "statusCode") {
            Write-Host "✅ Function executed successfully!" -ForegroundColor Green
        }
        
        Remove-Item "test-result.json" -Force
    }
    
    Remove-Item "test-payload.json" -Force
} else {
    Write-Host "❌ Configuration update failed" -ForegroundColor Red
}

Write-Host "5. Fix attempt completed!" -ForegroundColor Cyan