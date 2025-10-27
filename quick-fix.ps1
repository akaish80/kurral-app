# Quick fix for Lambda handler issue
Write-Host "Quick Lambda fix..." -ForegroundColor Cyan

# Test local module loading first
Write-Host "Testing local module loading..." -ForegroundColor Yellow
npm run build

if (Test-Path "dist\handlers\putItem.js") {
    Write-Host "✅ putItem.js exists" -ForegroundColor Green
    
    # Test loading the module
    try {
        $result = node -e "const handler = require('./dist/handlers/putItem'); console.log('Handler type:', typeof handler.putItemHandler); console.log('SUCCESS');"
        Write-Host "✅ Local module loading works" -ForegroundColor Green
    } catch {
        Write-Host "❌ Local module loading failed" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "❌ putItem.js not found" -ForegroundColor Red
    exit 1
}

# Try updating Lambda with Node.js 18.x (more stable)
Write-Host "Updating Lambda function..." -ForegroundColor Yellow

# First update runtime
aws lambda update-function-configuration --function-name kurall-app-prod-putItemFunction --runtime nodejs18.x --region us-east-1

# Wait for update
Start-Sleep -Seconds 5

# Then update code with fresh package
Write-Host "Creating fresh deployment package..." -ForegroundColor Yellow
$tempDir = "temp-fix"
if (Test-Path $tempDir) { Remove-Item $tempDir -Recurse -Force }
New-Item -ItemType Directory -Path $tempDir | Out-Null

Copy-Item -Path "dist\*" -Destination $tempDir -Recurse
Copy-Item -Path "package.json" -Destination $tempDir
Copy-Item -Path "node_modules" -Destination $tempDir -Recurse

$zipFile = "quick-fix.zip"
if (Test-Path $zipFile) { Remove-Item $zipFile -Force }

Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory((Resolve-Path $tempDir), (Join-Path (Get-Location) $zipFile))
Remove-Item $tempDir -Recurse -Force

aws lambda update-function-code --function-name kurall-app-prod-putItemFunction --zip-file "fileb://$zipFile" --region us-east-1

Remove-Item $zipFile -Force

Write-Host "✅ Lambda function updated!" -ForegroundColor Green
Write-Host "Test the function now." -ForegroundColor Yellow