"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = __importDefault(require("express"));
// Create Express app
const app = (0, express_1.default)();
app.use(express_1.default.json());
// Mock Lambda context
const mockContext = {
    callbackWaitsForEmptyEventLoop: false,
    functionName: 'test-function',
    functionVersion: '$LATEST',
    invokedFunctionArn: 'arn:aws:lambda:us-east-1:123456789012:function:test-function',
    memoryLimitInMB: '128',
    awsRequestId: 'mock-request-id',
    logGroupName: '/aws/lambda/test-function',
    logStreamName: '2023/10/25/[$LATEST]mock-stream',
    getRemainingTimeInMillis: () => 30000,
    done: () => { },
    fail: () => { },
    succeed: () => { }
};
// Set environment variables for local testing
process.env.THIRUKURRAL_DATA_TABLE = 'thirukurral_data_dev';
process.env.ADIKARAM_MASTER_TABLE = 'adikaram_master_dev';
// Helper function to create mock API Gateway event
function createMockEvent(httpMethod, path, body, queryStringParameters, pathParameters) {
    return {
        httpMethod,
        path,
        body: body || null,
        headers: {},
        multiValueHeaders: {},
        isBase64Encoded: false,
        pathParameters: pathParameters || null,
        queryStringParameters: queryStringParameters || null,
        multiValueQueryStringParameters: null,
        stageVariables: null,
        requestContext: {
            accountId: '123456789012',
            apiId: 'mock-api',
            protocol: 'HTTP/1.1',
            httpMethod,
            path,
            stage: 'dev',
            requestId: 'mock-request',
            requestTime: '25/Oct/2025:00:00:00 +0000',
            requestTimeEpoch: Date.now(),
            resourceId: 'mock-resource',
            resourcePath: path,
            identity: {
                accessKey: null,
                accountId: null,
                apiKey: null,
                apiKeyId: null,
                caller: null,
                cognitoAuthenticationProvider: null,
                cognitoAuthenticationType: null,
                cognitoIdentityId: null,
                cognitoIdentityPoolId: null,
                principalOrgId: null,
                sourceIp: '127.0.0.1',
                user: null,
                userAgent: 'test-agent',
                userArn: null,
                clientCert: null
            },
            authorizer: null
        },
        resource: path
    };
}
// Test handler loading and provide debugging info
async function testHandlerLoading() {
    console.log('🔍 Testing handler loading...');
    try {
        // Test direct require paths
        console.log('\n📁 Testing direct module imports:');
        // Test 1: Direct import from built files
        try {
            const getAllItems = require('../dist/handlers/get-all-items');
            console.log('✅ get-all-items:', typeof getAllItems.getAllItemsHandler);
        }
        catch (error) {
            console.log('❌ get-all-items:', error.message);
        }
        try {
            const getById = require('../dist/handlers/get-by-id');
            console.log('✅ get-by-id:', typeof getById.getByIdHandler);
        }
        catch (error) {
            console.log('❌ get-by-id:', error.message);
        }
        try {
            const putItem = require('../dist/handlers/putItem');
            console.log('✅ putItem:', typeof putItem.putItemHandler);
        }
        catch (error) {
            console.log('❌ putItem:', error.message);
        }
        // Test 2: Dynamic imports
        console.log('\n📦 Testing dynamic imports:');
        const putItemHandler = await Promise.resolve().then(() => __importStar(require('../dist/handlers/putItem')));
        console.log('✅ Dynamic putItem import:', typeof putItemHandler.putItemHandler);
    }
    catch (error) {
        console.error('❌ Handler loading test failed:', error);
    }
}
// Load handlers dynamically to debug the issue
async function loadHandlers() {
    try {
        const { getAllItemsHandler } = await Promise.resolve().then(() => __importStar(require('../dist/handlers/get-all-items')));
        const { getByIdHandler } = await Promise.resolve().then(() => __importStar(require('../dist/handlers/get-by-id')));
        const { putItemHandler } = await Promise.resolve().then(() => __importStar(require('../dist/handlers/putItem')));
        return { getAllItemsHandler, getByIdHandler, putItemHandler };
    }
    catch (error) {
        console.error('Error loading handlers:', error);
        throw error;
    }
}
// Routes
app.get('/items', async (req, res) => {
    try {
        console.log('📥 GET /items request');
        const { getAllItemsHandler } = await loadHandlers();
        const event = createMockEvent('GET', '/items', undefined, req.query);
        const result = await getAllItemsHandler(event, mockContext, () => { });
        res.status(result.statusCode).json(JSON.parse(result.body));
    }
    catch (error) {
        console.error('Error in GET /items:', error);
        res.status(500).json({ error: error.message });
    }
});
app.get('/items/:id', async (req, res) => {
    try {
        console.log('📥 GET /items/:id request');
        const { getByIdHandler } = await loadHandlers();
        const event = createMockEvent('GET', `/items/${req.params.id}`, undefined, req.query, { id: req.params.id });
        const result = await getByIdHandler(event, mockContext, () => { });
        res.status(result.statusCode).json(JSON.parse(result.body));
    }
    catch (error) {
        console.error('Error in GET /items/:id:', error);
        res.status(500).json({ error: error.message });
    }
});
app.post('/items', async (req, res) => {
    try {
        console.log('📥 POST /items request');
        const { putItemHandler } = await loadHandlers();
        const event = createMockEvent('POST', '/items', JSON.stringify(req.body));
        const result = await putItemHandler(event, mockContext, () => { });
        res.status(result.statusCode).json(JSON.parse(result.body));
    }
    catch (error) {
        console.error('Error in POST /items:', error);
        res.status(500).json({ error: error.message });
    }
});
// Debug endpoint
app.get('/debug', async (req, res) => {
    try {
        await testHandlerLoading();
        res.json({
            message: 'Debug test completed - check console output',
            environment: {
                THIRUKURRAL_DATA_TABLE: process.env.THIRUKURRAL_DATA_TABLE,
                ADIKARAM_MASTER_TABLE: process.env.ADIKARAM_MASTER_TABLE
            }
        });
    }
    catch (error) {
        res.status(500).json({ error: error.message });
    }
});
const port = 3001;
// Start server
async function startServer() {
    console.log('🚀 Starting local development server...');
    // Run initial handler test
    await testHandlerLoading();
    app.listen(port, () => {
        console.log(`\n🌐 Local development server running on http://localhost:${port}`);
        console.log('\n📋 Available endpoints:');
        console.log('  GET    /items          - Get all items');
        console.log('  GET    /items/:id      - Get item by ID');
        console.log('  POST   /items          - Create new item');
        console.log('  GET    /debug          - Run debug tests');
        console.log('\n🔧 Use /debug to test handler loading');
    });
}
startServer().catch(console.error);
