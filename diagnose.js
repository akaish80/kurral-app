// Simple Lambda diagnostic
const { execSync } = require('child_process');

console.log('🔍 Lambda Diagnostic');

// 1. Test local handler
console.log('\n1. Testing local handler...');
try {
    const handler = require('./dist/handlers/put-Item');
    console.log('✅ Handler loads successfully');
    console.log('✅ Handler type:', typeof handler.putItemHandler);
} catch (error) {
    console.log('❌ Local handler failed:', error.message);
    process.exit(1);
}

// 2. Test AWS credentials
console.log('\n2. Testing AWS credentials...');
try {
    const identity = execSync('aws sts get-caller-identity', { encoding: 'utf8' });
    console.log('✅ AWS credentials working');
    const parsed = JSON.parse(identity);
    console.log('Account ID:', parsed.Account);
} catch (error) {
    console.log('❌ AWS credentials issue:', error.message);
    console.log('Please run: aws configure');
    process.exit(1);
}

// 3. Check Lambda function exists
console.log('\n3. Checking Lambda function...');
try {
    const config = execSync('aws lambda get-function-configuration --function-name kurall-app-prod-putItemFunction --region us-east-1', { encoding: 'utf8' });
    const functionConfig = JSON.parse(config);
    console.log('✅ Function exists');
    console.log('Current handler:', functionConfig.Handler);
    console.log('Current runtime:', functionConfig.Runtime);
    console.log('Function ARN:', functionConfig.FunctionArn);
    
    if (functionConfig.Handler === 'dist/handlers/putItem.putItemHandler') {
        console.log('✅ Handler path is correct');
    } else {
        console.log('❌ Handler path is wrong! Should be: dist/handlers/putItem.putItemHandler');
    }
} catch (error) {
    console.log('❌ Function check failed:', error.message);
    console.log('Function might not exist or wrong region/name');
}

console.log('\n✅ Diagnostic complete!');