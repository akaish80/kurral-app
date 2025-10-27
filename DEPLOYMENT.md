# Deployment Guide

This guide explains how to deploy the Kurall App to AWS using different methods.

## Prerequisites

Before deploying, ensure you have the following installed:

1. **AWS CLI** - [Installation Guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
2. **AWS SAM CLI** - [Installation Guide](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/serverless-sam-cli-install.html)
3. **Node.js 18+** - [Download](https://nodejs.org/)
4. **Git** - [Download](https://git-scm.com/)

## AWS Configuration

Configure your AWS credentials:

```bash
aws configure
```

Enter your:
- AWS Access Key ID
- AWS Secret Access Key  
- Default region (e.g., `us-east-1`)
- Default output format (`json`)

## Deployment Methods

### Method 1: Using PowerShell Script (Recommended for Windows)

```powershell
# Deploy to development environment
.\deploy.ps1 dev

# Deploy to staging environment
.\deploy.ps1 staging

# Deploy to production environment
.\deploy.ps1 prod

# Deploy with guided setup (first time)
.\deploy.ps1 dev -Guided

# Skip build step (if already built)
.\deploy.ps1 dev -SkipBuild
```

### Method 2: Using Batch Script

```cmd
# Deploy to development environment
deploy.bat dev

# Deploy to staging environment
deploy.bat staging

# Deploy to production environment
deploy.bat prod
```

### Method 3: Using NPM Scripts

```bash
# Install dependencies and run tests
npm install
npm test

# Build and package
npm run package

# Deploy with guided setup (first time only)
npm run deploy

# Deploy to production
npm run deploy:prod

# Start local API for testing
npm run local:api

# Sync changes for development
npm run sync

# View logs
npm run logs
```

### Method 4: Manual SAM Commands

```bash
# Build the application
npm run build
sam build

# Deploy with guided setup (first time)
sam deploy --guided

# Deploy to specific environment
sam deploy --config-env production

# Deploy without confirmation (CI/CD)
sam deploy --config-env production --no-confirm-changeset --no-fail-on-empty-changeset
```

## Environment Configuration

The application supports three environments:

### Development (`dev`)
- Stack Name: `kurall-app-dev`
- Tables: `thirukurral_data_dev`, `adikaram_master_dev`, `paal_table_dev`
- Changeset confirmation: Required

### Staging (`staging`)
- Stack Name: `kurall-app-staging`
- Tables: `thirukurral_data_staging`, `adikaram_master_staging`, `paal_table_staging`
- Changeset confirmation: Required

### Production (`prod`)
- Stack Name: `kurall-app-prod`
- Tables: `thirukurral_data_prod`, `adikaram_master_prod`, `paal_table_prod`
- Changeset confirmation: Disabled (for automated deployments)

## First Time Deployment

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd kurall-app
   ```

2. **Install dependencies:**
   ```bash
   npm install
   ```

3. **Run tests:**
   ```bash
   npm test
   ```

4. **Deploy with guided setup:**
   ```powershell
   .\deploy.ps1 dev -Guided
   ```
   
   Or using SAM directly:
   ```bash
   sam deploy --guided
   ```

5. **Follow the prompts:**
   - Stack Name: `kurall-app-dev` (or your preferred name)
   - AWS Region: `us-east-1` (or your preferred region)
   - Confirm changes before deploy: `Y`
   - Allow SAM CLI IAM role creation: `Y`
   - Save parameters to samconfig.toml: `Y`

## Local Development

### Start Local API
```bash
npm run local:api
```
The API will be available at `http://localhost:3000`

### Test Local Functions
```bash
# Test putItem function
sam local invoke putItemFunction --event events/event-post-thirukurral.json

# Test get-all-items function
sam local invoke getAllItemsFunction --event events/event-get-all-thirukurral.json

# Test get-by-id function
sam local invoke getByIdFunction --event events/event-get-thirukurral-by-id.json
```

### Sync Changes (Live Development)
```bash
npm run sync
```
This will watch for changes and automatically sync them to AWS.

## CI/CD with GitHub Actions

The repository includes a GitHub Actions workflow (`.github/workflows/deploy.yml`) that automatically:

1. **On push to `develop` branch:** Deploy to development environment
2. **On push to `main` branch:** Deploy to staging, then production (with manual approval)

### Required GitHub Secrets

Set the following secrets in your GitHub repository:

- `AWS_ACCESS_KEY_ID`: Your AWS access key
- `AWS_SECRET_ACCESS_KEY`: Your AWS secret key

### Environment Protection Rules

Configure environment protection rules in GitHub:

1. Go to Settings → Environments
2. Create environments: `development`, `staging`, `production`
3. Add protection rules for production (require reviews, restrict branches)

## Monitoring and Troubleshooting

### View Stack Outputs
```bash
aws cloudformation describe-stacks --stack-name kurall-app-dev --query "Stacks[0].Outputs"
```

### View Logs
```bash
# View logs for all functions
npm run logs

# View logs for specific function
sam logs -n getAllItemsFunction --stack-name kurall-app-dev --tail
```

### CloudWatch Logs
Lambda function logs are automatically sent to CloudWatch. Access them via:
- AWS Console → CloudWatch → Log groups
- Log group format: `/aws/lambda/kurall-app-dev-getAllItemsFunction-XXXXX`

### API Gateway Logs
Enable API Gateway logging in the AWS console for request/response debugging.

## Cost Optimization

### DynamoDB
- Development: 2-5 RCU/WCU (very low cost)
- Production: Scale based on actual usage
- Consider on-demand billing for unpredictable workloads

### Lambda
- Included in AWS Free Tier (1M requests/month)
- Optimize memory allocation based on performance testing

### API Gateway
- Included in AWS Free Tier (1M API calls/month)
- Enable caching for frequently accessed data

## Security Considerations

1. **IAM Roles:** Lambda functions use least-privilege IAM roles
2. **API Keys:** Consider adding API key authentication for production
3. **CORS:** Configure CORS settings based on your frontend requirements
4. **VPC:** Consider placing functions in VPC for enhanced security
5. **Encryption:** DynamoDB encryption at rest is enabled by default

## Cleanup

To remove all resources:

```bash
# Delete the CloudFormation stack
aws cloudformation delete-stack --stack-name kurall-app-dev

# Or using SAM
sam delete --stack-name kurall-app-dev
```

## Support

For issues or questions:
1. Check CloudWatch logs for errors
2. Verify AWS credentials and permissions
3. Ensure all prerequisites are installed
4. Review the GitHub repository issues