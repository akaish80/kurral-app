// Create clients and set shared const values outside of the handler.

// Create a DocumentClient that represents the query to add an item
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, PutCommand } from '@aws-sdk/lib-dynamodb';
import { APIGatewayProxyEvent, APIGatewayProxyResult } from 'aws-lambda';

const client = new DynamoDBClient({});
const ddbDocClient = DynamoDBDocumentClient.from(client);

// Get the DynamoDB table names from environment variables
const thirukurralDataTable = process.env.THIRUKURRAL_DATA_TABLE;
const adikaramMasterTable = process.env.ADIKARAM_MASTER_TABLE;
const paalTable = process.env.PAAL_TABLE;

interface ThirukurralData {
    Index: number;
    Tamil: string;
    line1: string;
    line2: string;
    KalaignarUrai: string;
    MuVaUrai: string;
    SolomonPaapaiyaUrai: string;
    English: string;
    EnglishMeaning: string;
    Transliteration: string;
}

interface AdikaramMaster {
    Index: number;
    Tamil: string;
    English: string;
    Transliteration: string;
    kurralStart: number;
    kurralEnd: number;
}

interface PaalTableItem {
    Index: number;
    Tamil: string;
    English: string;
    Transliteration: string;
    adikaramStart: number;
    adikaramEnd: number;
    adikaram: string[];
}

interface RequestBody {
    table: 'thirukurral_data' | 'adikaram_master' | 'paal_table';
    data: ThirukurralData | AdikaramMaster | PaalTableItem;
}

/**
 * A simple example includes a HTTP post method to add one item to a DynamoDB table.
 */
export const putItemHandler = async (event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> => {
    if (event.httpMethod !== 'POST') {
        throw new Error(`postMethod only accepts POST method, you tried: ${event.httpMethod} method.`);
    }
    // All log statements are written to CloudWatch
    console.info('received:', event);

    // Get table and data from the body of the request
    const body: RequestBody = JSON.parse(event.body || '{}');

    if (!body.table || !body.data) {
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 400,
            body: JSON.stringify({
                message: 'Invalid request body. Required: table and data fields.',
                example: {
                    table: 'thirukurral_data',
                    data: { kurral_id: 1, adikaram_number: 1, kurral_tamil: 'அகர முதல எழுத்தெல்லாம்' }
                }
            })
        };
        return errorResponse;
    }

    // Determine which table to use
    let tableName: string | undefined;
    if (body.table === 'thirukurral_data') {
        tableName = thirukurralDataTable;
    } else if (body.table === 'adikaram_master') {
        tableName = adikaramMasterTable;
    } else if (body.table === 'paal_table') {
        tableName = paalTable;
    }

    if (!tableName) {
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 500,
            body: JSON.stringify({ message: 'Table configuration not found in environment variables' })
        };
        return errorResponse;
    }

    // Creates a new item, or replaces an old item with a new item
    const params = {
        TableName: tableName,
        Item: body.data
    };

    try {
        const data = await ddbDocClient.send(new PutCommand(params));
        console.log(`Success - item added or updated in ${body.table}`, data);
    } catch (err) {
        console.log("Error", (err as Error).stack);
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 500,
            body: JSON.stringify({ message: 'Failed to add item to database', error: (err as Error).message })
        };
        return errorResponse;
    }

    const response: APIGatewayProxyResult = {
        statusCode: 200,
        body: JSON.stringify({
            message: `Item successfully added to ${body.table}`,
            data: body.data
        })
    };

    // All log statements are written to CloudWatch
    console.info(`response from: ${event.path} statusCode: ${response.statusCode} body: ${response.body}`);
    return response;
};