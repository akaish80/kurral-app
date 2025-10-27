# Deploy Lambda functions using AWS CLI without SAM
param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("dev", "staging", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1"
)

Write-Host "Deploying Lambda functions using AWS CLI" -ForegroundColor Cyan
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

# Build the project first
Write-Host "Building TypeScript project..." -ForegroundColor Cyan
npm run build

# Create deployment package
Write-Host "Creating deployment package..." -ForegroundColor Cyan
$packageDir = "lambda-package"
if (Test-Path $packageDir) {
    Remove-Item $packageDir -Recurse -Force
}
New-Item -ItemType Directory -Path $packageDir

# Copy built files
Copy-Item -Path "dist\*" -Destination $packageDir -Recurse
Copy-Item -Path "package.json" -Destination $packageDir
Copy-Item -Path "node_modules" -Destination $packageDir -Recurse

# Create zip file for each function
$functions = @(
    @{Name="getAllItemsFunction"; Handler="dist/handlers/get-all-items.getAllItemsHandler"; File="get-all-items.zip"},
    @{Name="getByIdFunction"; Handler="dist/handlers/get-by-id.getByIdHandler"; File="get-by-id.zip"},
    @{Name="putItemFunction"; Handler="dist/handlers/putItem.putItemHandler"; File="putItem.zip"}
)

foreach ($func in $functions) {
    Write-Host "Creating package for $($func.Name)..." -ForegroundColor Yellow
    
    # Create zip file
    $zipPath = "$($func.File)"
    if (Test-Path $zipPath) {
        Remove-Item $zipPath -Force
    }
    
    # Use PowerShell to create zip
    Compress-Archive -Path "$packageDir\*" -DestinationPath $zipPath
    
    Write-Host "Created $zipPath" -ForegroundColor Green
}

# Deploy infrastructure first (tables)
Write-Host "Deploying infrastructure..." -ForegroundColor Cyan
.\deploy-aws-cli.ps1 -Environment $Environment -Region $Region

# Get table names from stack outputs
$stackName = "kurall-app-$Environment"
try {
    $outputs = aws cloudformation describe-stacks --stack-name $stackName --region $Region --query "Stacks[0].Outputs" | ConvertFrom-Json
     $thirukurralTable = ($outputs | Where-Object {$_.OutputKey -eq "ThirukurralDataTableName"}).OutputValue
     $adikaramTable = ($outputs | Where-Object {$_.OutputKey -eq "AdikaramMasterTableName"}).OutputValue
     $paalTable = ($outputs | Where-Object {$_.OutputKey -eq "PaalTableName"}).OutputValue
    
    Write-Host "Table names retrieved:" -ForegroundColor Green
    Write-Host "  Thirukurral: $thirukurralTable" -ForegroundColor White
    Write-Host "  Adikaram: $adikaramTable" -ForegroundColor White
     Write-Host "  Paal: $paalTable" -ForegroundColor White
} catch {
    Write-Host "Could not retrieve table names from stack" -ForegroundColor Red
    exit 1
}

# Create or update Lambda functions
foreach ($func in $functions) {
    $functionName = "kurall-app-$Environment-$($func.Name)"
    Write-Host "Deploying function: $functionName..." -ForegroundColor Cyan
    
    # Check if function exists using proper error handling
    $functionExists = $false
    try {
        $result = aws lambda get-function --function-name $functionName --region $Region 2>&1
        if ($LASTEXITCODE -eq 0) {
            $functionExists = $true
            Write-Host "Function exists, updating..." -ForegroundColor Yellow
        }
    } catch {
        $functionExists = $false
    }
    
    # If get-function failed with ResourceNotFound, function doesn't exist
    if ($result -like "*ResourceNotFoundException*" -or $LASTEXITCODE -ne 0) {
        $functionExists = $false
        Write-Host "Function does not exist, creating..." -ForegroundColor Yellow
    }
    
    if ($functionExists) {
        Write-Host "Updating existing function..." -ForegroundColor Yellow
        aws lambda update-function-code --function-name $functionName --zip-file "fileb://$($func.File)" --region $Region
        
        # Update environment variables
        aws lambda update-function-configuration --function-name $functionName --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable,PAAL_TABLE=$paalTable}" --region $Region
    } else {
        Write-Host "Creating new function..." -ForegroundColor Yellow
        
        # Create IAM role for Lambda if it doesn't exist
        $roleName = "kurall-app-lambda-role-$Environment"
        try {
            aws iam get-role --role-name $roleName 2>$null | Out-Null
        } catch {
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
            aws iam create-role --role-name $roleName --assume-role-policy-document "file://trust-policy.json"
            aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
            aws iam attach-role-policy --role-name $roleName --policy-arn "arn:aws:iam::aws:policy/AmazonDynamoDBFullAccess"
            
            # Wait for role to be available
            Start-Sleep -Seconds 10
            Remove-Item "trust-policy.json" -Force
        }
        
        $roleArn = (aws iam get-role --role-name $roleName --query "Role.Arn" --output text)
        
        aws lambda create-function --function-name $functionName --runtime "nodejs22.x" --role $roleArn --handler $($func.Handler) --zip-file "fileb://$($func.File)" --environment "Variables={THIRUKURRAL_DATA_TABLE=$thirukurralTable,ADIKARAM_MASTER_TABLE=$adikaramTable,PAAL_TABLE=$paalTable}" --region $Region
    }
    
    Write-Host "Function $functionName deployed successfully" -ForegroundColor Green
}

# Clean up
Remove-Item $packageDir -Recurse -Force
Remove-Item "*.zip" -Force

Write-Host "Lambda deployment completed!" -ForegroundColor Green
Write-Host "Functions deployed:" -ForegroundColor White
foreach ($func in $functions) {
    $functionName = "kurall-app-$Environment-$($func.Name)"
    Write-Host "  - $functionName" -ForegroundColor White
}