# Quick fix for Lambda function
Write-Host "Creating corrected deployment package..." -ForegroundColor Yellow

# Clean up old files
if (Test-Path "lambda-fix.zip") { Remove-Item "lambda-fix.zip" -Force }
$tempDir = "temp-fix"
if (Test-Path $tempDir) { Remove-Item $tempDir -Recurse -Force }

# Create temp directory and copy files
New-Item -ItemType Directory -Path $tempDir | Out-Null
Copy-Item -Path "dist\*" -Destination $tempDir -Recurse
Copy-Item -Path "package.json" -Destination $tempDir
Copy-Item -Path "node_modules" -Destination $tempDir -Recurse

# Create zip
Add-Type -AssemblyName System.IO.Compression.FileSystem
$tempDirPath = Resolve-Path $tempDir
$zipFilePath = Join-Path (Get-Location) "lambda-fix.zip"
[System.IO.Compression.ZipFile]::CreateFromDirectory($tempDirPath, $zipFilePath)

# Cleanup temp directory
Remove-Item $tempDir -Recurse -Force

Write-Host "Package created: lambda-fix.zip" -ForegroundColor Green

# Update the putItemFunction
Write-Host "Updating putItemFunction..." -ForegroundColor Yellow
aws lambda update-function-code --function-name kurall-app-prod-putItemFunction --zip-file "fileb://lambda-fix.zip" --region us-east-1

Write-Host "Update completed!" -ForegroundColor Green
Remove-Item "lambda-fix.zip" -Force