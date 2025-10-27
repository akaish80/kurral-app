// Import putItemHandler function from putItem.ts 
import { putItemHandler } from '../../../src/handlers/put-Item';
// Import dynamodb from aws-sdk 
import { DynamoDBDocumentClient, PutCommand } from '@aws-sdk/lib-dynamodb';
import { mockClient } from "aws-sdk-client-mock";
import { APIGatewayProxyEvent } from 'aws-lambda';

// This includes all tests for putItemHandler() 
describe('Test putItemHandler', function () { 
    const ddbMock = mockClient(DynamoDBDocumentClient);
 
    beforeEach(() => {
        ddbMock.reset();
    });
 
    // This test invokes putItemHandler() and compare the result  
    it('should add thirukurral data to the table', async () => { 
        const thirukurralData = { 
            kurral_id: 1, 
            adikaram_number: 1, 
            kurral_tamil: 'அகர முதல எழுத்தெல்லாம் ஆதி', 
            kurral_english: 'A, as its first of letters, every speech maintains',
            explanation_tamil: 'எழுத்துக்கள் எல்லாவற்றிற்கும் அகரம் முதன்மையானது',
            explanation_english: 'The letter A is the first and foremost of all letters'
        };
        
        const requestBody = {
            table: 'thirukurral_data' as const,
            data: thirukurralData
        };
 
        // Return the specified value whenever the spied put function is called 
        ddbMock.on(PutCommand).resolves({}); 
 
        const event: Partial<APIGatewayProxyEvent> = { 
            httpMethod: 'POST', 
            body: JSON.stringify(requestBody),
            path: '/items',
            pathParameters: null,
            queryStringParameters: null,
            headers: {},
            multiValueHeaders: {},
            requestContext: {} as any,
            resource: '',
            stageVariables: null,
            isBase64Encoded: false
        }; 
     
        // Invoke putItemHandler() 
        const result = await putItemHandler(event as APIGatewayProxyEvent); 
        
        const expectedResult = { 
            statusCode: 200, 
            body: JSON.stringify({
                message: 'Item successfully added to thirukurral_data',
                data: thirukurralData
            })
        }; 
 
        // Compare the result with the expected result 
        expect(result).toEqual(expectedResult); 
    });

    it('should add adikaram master data to the table', async () => { 
        const adikaramData = { 
            adikaram_number: 1, 
            adikaram_name_tamil: 'அறத்துப்பால்', 
            adikaram_name_english: 'Righteousness',
            pal_number: 1,
            pal_name_tamil: 'பாயிரம்',
            pal_name_english: 'Prologue'
        };
        
        const requestBody = {
            table: 'adikaram_master' as const,
            data: adikaramData
        };
 
        // Return the specified value whenever the spied put function is called 
        ddbMock.on(PutCommand).resolves({}); 
 
        const event: Partial<APIGatewayProxyEvent> = { 
            httpMethod: 'POST', 
            body: JSON.stringify(requestBody),
            path: '/items',
            pathParameters: null,
            queryStringParameters: null,
            headers: {},
            multiValueHeaders: {},
            requestContext: {} as any,
            resource: '',
            stageVariables: null,
            isBase64Encoded: false
        }; 
     
        // Invoke putItemHandler() 
        const result = await putItemHandler(event as APIGatewayProxyEvent); 
        
        const expectedResult = { 
            statusCode: 200, 
            body: JSON.stringify({
                message: 'Item successfully added to adikaram_master',
                data: adikaramData
            })
        }; 
 
        // Compare the result with the expected result 
        expect(result).toEqual(expectedResult); 
    }); 
});