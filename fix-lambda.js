// Lambda fix script
const { execSync } = require('child_process');
const fs = require('fs');

console.log('🔧 Lambda Function Fix Script');

// 1. Test local handler
console.log('\n1. Testing local handler...');
try {
    const handler = require('./dist/handlers/put-Item');
    console.log('✅ Handler type:', typeof handler.putItemHandler);
    console.log('✅ Handler name:', handler.putItemHandler.name);
} catch (error) {
    console.log('❌ Local handler error:', error.message);
    process.exit(1);
}

// 2. Get current function configuration
console.log('\n2. Getting current function configuration...');
try {
    const configResult = execSync('aws lambda get-function-configuration --function-name kurall-app-prod-putItemFunction --region us-east-1', { encoding: 'utf8' });
    const config = JSON.parse(configResult);
    console.log('Current handler:', config.Handler);
    console.log('Current runtime:', config.Runtime);
    
    if (config.Handler !== 'dist/handlers/putItem.putItemHandler') {
        console.log('❌ Handler path is incorrect!');
        
        // 3. Update handler configuration
        console.log('\n3. Updating handler configuration...');
        execSync(`aws lambda update-function-configuration --function-name kurall-app-prod-putItemFunction --handler "dist/handlers/putItem.putItemHandler" --region us-east-1`, { encoding: 'utf8' });
        console.log('✅ Handler configuration updated');
    } else {
        console.log('✅ Handler path is correct');
    }
} catch (error) {
    console.log('❌ Configuration error:', error.message);
}

// 4. Test the function
console.log('\n4. Testing the function...');
try {
    const testPayload = {
        httpMethod: "POST",
        path: "/items",
        body: JSON.stringify({
            table: "thirukurral_data",
            data: {
                kurral_id: 9999,
                adikaram_number: 133,
                kurral_tamil: "Test கடவுள் வாழ்த்து"
            }
        })
    };
    
    fs.writeFileSync('test-payload.json', JSON.stringify(testPayload));
    
    const testResult = execSync('aws lambda invoke --function-name kurall-app-prod-putItemFunction --region us-east-1 --payload file://test-payload.json test-result.json', { encoding: 'utf8' });
    
    const result = fs.readFileSync('test-result.json', 'utf8');
    console.log('Function result:', result);
    
    if (result.includes('ImportModuleError')) {
        console.log('❌ Still has module error');
    } else if (result.includes('statusCode')) {
        console.log('✅ Function executed successfully!');
    }
    
    // Clean up
    fs.unlinkSync('test-result.json');
    fs.unlinkSync('test-payload.json');
    
} catch (error) {
    console.log('❌ Test error:', error.message);
}

console.log('\n✅ Fix script completed!');