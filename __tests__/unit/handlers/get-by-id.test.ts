// Import getByIdHandler function from get-by-id.ts 
import { getByIdHandler } from '../../../src/handlers/get-by-id'; 
// Import dynamodb from aws-sdk 
import { DynamoDBDocumentClient, GetCommand } from '@aws-sdk/lib-dynamodb';
import { mockClient } from "aws-sdk-client-mock";
import { APIGatewayProxyEvent } from 'aws-lambda';
 
// This includes all tests for getByIdHandler() 
describe('Test getByIdHandler', () => { 
    const ddbMock = mockClient(DynamoDBDocumentClient);
 
    beforeEach(() => {
        ddbMock.reset();
    });
 
    // This test invokes getByIdHandler() for thirukurral data
    it('should get thirukurral item by kurral_id', async () => { 
        const item = { 
            kurral_id: 1, 
            adikaram_number: 1, 
            kurral_tamil: 'அகர முதல எழுத்தெல்லாம் ஆதி',
            kurral_english: 'A, as its first of letters, every speech maintains'
        }; 
 
        // Return the specified value whenever the spied get function is called 
        ddbMock.on(GetCommand).resolves({
            Item: item,
        }); 
 
        const event: Partial<APIGatewayProxyEvent> = { 
            httpMethod: 'GET', 
            pathParameters: { 
                id: '1' 
            },
            queryStringParameters: { table: 'thirukurral_data' },
            path: '/items/1',
            headers: {},
            multiValueHeaders: {},
            requestContext: {} as any,
            resource: '',
            stageVariables: null,
            isBase64Encoded: false,
            body: null
        };
 
        // Invoke getByIdHandler() 
        const result = await getByIdHandler(event as APIGatewayProxyEvent); 
 
        const expectedResult = { 
            statusCode: 200, 
            body: JSON.stringify({
                table: 'thirukurral_data',
                item: item
            })
        }; 
 
        // Compare the result with the expected result 
        expect(result).toEqual(expectedResult); 
    });

    // This test invokes getByIdHandler() for adikaram master
    it('should get adikaram item by adikaram_number', async () => { 
        const item = { 
            adikaram_number: 1, 
            adikaram_name_tamil: 'கடவுள் வாழ்த்து', 
            adikaram_name_english: 'The Praise of God',
            pal_number: 1
        }; 
 
        // Return the specified value whenever the spied get function is called 
        ddbMock.on(GetCommand).resolves({
            Item: item,
        }); 
 
        const event: Partial<APIGatewayProxyEvent> = { 
            httpMethod: 'GET', 
            pathParameters: { 
                id: '1' 
            },
            queryStringParameters: { table: 'adikaram_master' },
            path: '/items/1',
            headers: {},
            multiValueHeaders: {},
            requestContext: {} as any,
            resource: '',
            stageVariables: null,
            isBase64Encoded: false,
            body: null
        };
 
        // Invoke getByIdHandler() 
        const result = await getByIdHandler(event as APIGatewayProxyEvent); 
 
        const expectedResult = { 
            statusCode: 200, 
            body: JSON.stringify({
                table: 'adikaram_master',
                item: item
            })
        }; 
 
        // Compare the result with the expected result 
        expect(result).toEqual(expectedResult); 
    }); 
});