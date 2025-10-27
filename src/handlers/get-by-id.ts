// Create clients and set shared const values outside of the handler.

// Create a DocumentClient that represents the query to add an item
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, GetCommand } from '@aws-sdk/lib-dynamodb';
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

type PaalTableItem = ThirukurralData;

interface AdikaramMaster {
    Index: number;
    Tamil: string;
    English: string;
    Transliteration: string;
    kurralStart: number;
    kurralEnd: number;
}

/**
 * Get one item by id from Thirukurral DynamoDB tables.
 * Path: /thirukurral/{kurral_id} or /adikaram/{adikaram_number}
 * Query parameter 'table' can be 'thirukurral_data' or 'adikaram_master'
 */
export const getByIdHandler = async (event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> => {
    if (event.httpMethod !== 'GET') {
        throw new Error(`getMethod only accept GET method, you tried: ${event.httpMethod}`);
    }
    // All log statements are written to CloudWatch
    console.info('received:', event);

    // Get id from pathParameters from APIGateway because of `/{id}` at template.yaml
    const id = event.pathParameters?.id;
    const table = event.queryStringParameters?.table || 'thirukurral_data';

    if (!id) {
        const response: APIGatewayProxyResult = {
            statusCode: 400,
            body: JSON.stringify({ message: 'Missing id parameter' })
        };
        return response;
    }

    if (table !== 'thirukurral_data' && table !== 'adikaram_master' && table !== 'paal_table') {
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 400,
            body: JSON.stringify({ 
                message: 'Invalid table parameter. Must be "thirukurral_data", "adikaram_master", or "paal_table"' 
            })
        };
        return errorResponse;
    }

    let tableName: string | undefined = undefined;
    let keyName: string | undefined = undefined;
    if (table === 'thirukurral_data') {
        tableName = thirukurralDataTable;
        keyName = 'kurral_id';
    } else if (table === 'adikaram_master') {
        tableName = adikaramMasterTable;
        keyName = 'adikaram_number';
    } else if (table === 'paal_table') {
        tableName = paalTable;
        keyName = 'Index';
    }

    if (!tableName || !keyName) {
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 500,
            body: JSON.stringify({ message: 'Table configuration or key name not found in environment variables' })
        };
        return errorResponse;
    }

    // Get the item from the table
    const params = {
        TableName: tableName,
        Key: { [keyName]: parseInt(id) },
    };

    let item: ThirukurralData | AdikaramMaster | PaalTableItem | undefined;
    try {
        const data = await ddbDocClient.send(new GetCommand(params));
        item = data.Item as ThirukurralData | AdikaramMaster | PaalTableItem;
    } catch (err) {
        console.log("Error", err);
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 500,
            body: JSON.stringify({ 
                message: 'Failed to retrieve item from database',
                error: (err as Error).message 
            })
        };
        return errorResponse;
    }

    if (!item) {
        const response: APIGatewayProxyResult = {
            statusCode: 404,
            body: JSON.stringify({ 
                message: `Item not found with ${keyName}: ${id}`,
                table: table 
            })
        };
        return response;
    }

    const response: APIGatewayProxyResult = {
        statusCode: 200,
        body: JSON.stringify({
            table: table,
            item: item
        })
    };

    // All log statements are written to CloudWatch
    console.info(`response from: ${event.path} statusCode: ${response.statusCode} body: ${response.body}`);
    return response;
};