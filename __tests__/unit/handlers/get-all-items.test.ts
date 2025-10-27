// Import getAllItemsHandler function from get-all-items.ts 
import { getAllItemsHandler } from '../../../src/handlers/get-all-items';
// Import dynamodb from aws-sdk 
import { DynamoDBDocumentClient, ScanCommand } from '@aws-sdk/lib-dynamodb';
import { mockClient } from "aws-sdk-client-mock";
import { APIGatewayProxyEvent } from 'aws-lambda';
 
// This includes all tests for getAllItemsHandler() 
describe('Test getAllItemsHandler', () => { 
    const ddbMock = mockClient(DynamoDBDocumentClient);
 
    beforeEach(() => {
        ddbMock.reset();
    });
 
    it('should return thirukurral data items', async () => { 
        const items = [
            { 
                kurral_id: 1, 
                adikaram_number: 1, 
                kurral_tamil: 'அகர முதல எழுத்தெல்லாம் ஆதி',
                kurral_english: 'A, as its first of letters, every speech maintains'
            },
            { 
                kurral_id: 2, 
                adikaram_number: 1, 
                kurral_tamil: 'கற்றது கைமண்ணளவு கல்லாதது உலகளவு',
                kurral_english: 'What you have learned is a handful; What you haven\'t learned is the size of the world'
            }
        ]; 
 
        // Return the specified value whenever the spied scan function is called 
        ddbMock.on(ScanCommand).resolves({
            Items: items,
        }); 
 
        const event: Partial<APIGatewayProxyEvent> = { 
            httpMethod: 'GET',
            path: '/items',
            pathParameters: null,
            queryStringParameters: { table: 'thirukurral_data' },
            headers: {},
            multiValueHeaders: {},
            requestContext: {} as any,
            resource: '',
            stageVariables: null,
            isBase64Encoded: false,
            body: null
        };
 
        // Invoke getAllItemsHandler() 
        const result = await getAllItemsHandler(event as APIGatewayProxyEvent); 
 
        const expectedResult = { 
            statusCode: 200, 
            body: JSON.stringify({
                table: 'thirukurral_data',
                count: 2,
                items: items
            })
        }; 
 
        // Compare the result with the expected result 
        expect(result).toEqual(expectedResult); 
    });

    it('should return adikaram master data items', async () => { 
        const items = [
            { 
                adikaram_number: 1, 
                adikaram_name_tamil: 'கடவுள் வாழ்த்து', 
                adikaram_name_english: 'The Praise of God',
                pal_number: 1
            },
            { 
                adikaram_number: 2, 
                adikaram_name_tamil: 'வான்சிறப்பு', 
                adikaram_name_english: 'The Excellence of Rain',
                pal_number: 1
            }
        ]; 
 
        // Return the specified value whenever the spied scan function is called 
        ddbMock.on(ScanCommand).resolves({
            Items: items,
        }); 
 
        const event: Partial<APIGatewayProxyEvent> = { 
            httpMethod: 'GET',
            path: '/items',
            pathParameters: null,
            queryStringParameters: { table: 'adikaram_master' },
            headers: {},
            multiValueHeaders: {},
            requestContext: {} as any,
            resource: '',
            stageVariables: null,
            isBase64Encoded: false,
            body: null
        };
 
        // Invoke getAllItemsHandler() 
        const result = await getAllItemsHandler(event as APIGatewayProxyEvent); 
 
        const expectedResult = { 
            statusCode: 200, 
            body: JSON.stringify({
                table: 'adikaram_master',
                count: 2,
                items: items
            })
        }; 
 
        // Compare the result with the expected result 
        expect(result).toEqual(expectedResult); 
    }); 
});