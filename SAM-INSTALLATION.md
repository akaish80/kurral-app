# SAM CLI Installation Guide

AWS SAM CLI is not installed on your system. Here are several ways to install it:

## Option 1: Automated Installation (Recommended)

Run the automated installation script:

```powershell
.\install-sam.ps1
```

Or with specific package managers:

```powershell
# Using Chocolatey (if available)
.\install-sam.ps1 -UseChocolatey

# Using Winget (if available)
.\install-sam.ps1 -UseWinget
```

## Option 2: Manual Installation

### Via Package Managers

**Chocolatey:**
```powershell
# Install Chocolatey first if not installed
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install SAM CLI
choco install aws-sam-cli
```

**Winget:**
```powershell
winget install Amazon.SAM-CLI
```

### Direct Download

1. Go to: https://github.com/aws/aws-sam-cli/releases/latest
2. Download `AWS_SAM_CLI_64_PY3.msi`
3. Run the installer as Administrator
4. Restart your terminal

## Option 3: Alternative Deployment (Without SAM CLI)

If you prefer not to install SAM CLI, you can use AWS CLI directly:

```powershell
# Deploy using AWS CLI only
npm run deploy:aws-cli

# Deploy to production using AWS CLI
npm run deploy:aws-cli:prod

# Or run the script directly
.\deploy-aws-cli.ps1 dev
.\deploy-aws-cli.ps1 prod
```

**Note:** The AWS CLI deployment method creates the core resources but doesn't include API Gateway configuration. SAM CLI is recommended for complete automation.

## Option 4: Using Docker (Alternative)

If you have Docker installed:

```powershell
# Build using SAM CLI in Docker
docker run --rm -v ${PWD}:/var/task amazon/aws-sam-cli:latest sam build

# Deploy using SAM CLI in Docker  
docker run --rm -v ${PWD}:/var/task -v ~/.aws:/root/.aws amazon/aws-sam-cli:latest sam deploy --guided
```

## Verification

After installation, verify SAM CLI is working:

```powershell
sam --version
```

You should see output like: `SAM CLI, version 1.xx.x`

## Troubleshooting

### PATH Issues
If SAM CLI is installed but not recognized:

1. Restart your PowerShell/Command Prompt
2. Restart your computer
3. Manually add SAM CLI to your PATH:
   - Default location: `C:\Program Files\Amazon\AWSSAMCLI\bin\`

### Permission Issues
Run PowerShell as Administrator if you encounter permission errors.

### Alternative PATH
Some installations place SAM CLI in:
- `C:\Users\{username}\AppData\Roaming\Python\Python3x\Scripts\`
- `C:\Python3x\Scripts\`

## Next Steps

Once SAM CLI is installed, you can use the full deployment workflow:

```powershell
# Install SAM CLI first
npm run install:sam

# Then deploy normally
npm run deploy
npm run deploy:prod

# Or use the PowerShell scripts
.\deploy.ps1 dev -Guided
.\deploy.ps1 prod
```

## Additional Resources

- [AWS SAM CLI Installation Guide](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/serverless-sam-cli-install.html)
- [AWS SAM CLI User Guide](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/what-is-sam.html)
- [Troubleshooting SAM CLI](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/serverless-sam-cli-troubleshooting.html)