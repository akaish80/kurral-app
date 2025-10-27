const express = require('express');
const path = require('path');

// Set environment variables for local testing
process.env.THIRUKURRAL_DATA_TABLE = 'thirukurral_data_dev';
process.env.ADIKARAM_MASTER_TABLE = 'adikaram_master_dev';

console.log('🚀 Starting local development server...');
console.log('📁 Current directory:', process.cwd());
console.log('📦 Node modules path:', path.resolve('node_modules'));

// Test handler loading and provide debugging info
async function testHandlerLoading() {
  console.log('\n🔍 Testing handler loading...');
  
  try {
    // Test direct require paths
    console.log('\n📁 Testing direct module imports:');
    
    // Test 1: Check if dist folder exists
    const fs = require('fs');
    const distPath = path.resolve('dist');
    const handlersPath = path.resolve('dist/handlers');
    
    console.log('📂 Dist folder exists:', fs.existsSync(distPath));
    console.log('📂 Handlers folder exists:', fs.existsSync(handlersPath));
    
    if (fs.existsSync(handlersPath)) {
      const files = fs.readdirSync(handlersPath);
      console.log('📄 Files in handlers folder:', files);
    }
    
    // Test 2: Direct require from built files
    try {
      const getAllItems = require('../dist/handlers/get-all-items');
      console.log('✅ get-all-items loaded:', typeof getAllItems.getAllItemsHandler);
    } catch (error) {
      console.log('❌ get-all-items error:', error.message);
      console.log('   Full error:', error);
    }
    
    try {
      const getById = require('../dist/handlers/get-by-id');
      console.log('✅ get-by-id loaded:', typeof getById.getByIdHandler);
    } catch (error) {
      console.log('❌ get-by-id error:', error.message);
    }
    
    try {
      const putItem = require('../dist/handlers/put-Item');
      console.log('✅ putItem loaded:', typeof putItem.putItemHandler);
      
      // Test the actual function
      if (putItem.putItemHandler) {
        console.log('🧪 Testing putItem handler...');
        
        const mockEvent = {
          httpMethod: 'POST',
          body: JSON.stringify({
            table: 'thirukurral_data',
            data: {
              kurral_id: 999,
              adikaram_number: 1,
              kurral_tamil: 'test',
              kurral_english: 'test'
            }
          })
        };
        
        try {
          const result = await putItem.putItemHandler(mockEvent);
          console.log('🎉 Handler test result:', result.statusCode, JSON.parse(result.body).message || 'Success');
        } catch (handlerError) {
          console.log('❌ Handler execution error:', handlerError.message);
        }
      }
      
    } catch (error) {
      console.log('❌ putItem error:', error.message);
      console.log('   Stack:', error.stack);
    }
    
  } catch (error) {
    console.error('❌ Handler loading test failed:', error);
  }
}

// Create Express app
const app = express();
app.use(express.json());

// Debug endpoint
app.get('/debug', async (req, res) => {
  console.log('\n🔧 Debug endpoint called');
  await testHandlerLoading();
  res.json({ 
    message: 'Debug test completed - check console output',
    environment: {
      THIRUKURRAL_DATA_TABLE: process.env.THIRUKURRAL_DATA_TABLE,
      ADIKARAM_MASTER_TABLE: process.env.ADIKARAM_MASTER_TABLE,
      cwd: process.cwd(),
      nodeVersion: process.version
    }
  });
});

// Simple test endpoint
app.get('/test', (req, res) => {
  res.json({ message: 'Local server is working!' });
});

const port = 3001;

// Start server
app.listen(port, async () => {
  console.log(`\n🌐 Local development server running on http://localhost:${port}`);
  console.log('\n📋 Available endpoints:');
  console.log('  GET    /test          - Simple test');
  console.log('  GET    /debug         - Run debug tests');
  console.log('\n🔧 Visit http://localhost:3001/debug to test handler loading');
  
  // Run initial test
  await testHandlerLoading();
});