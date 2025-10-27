// Create clients and set shared const values outside of the handler.

// Create a DocumentClient that represents the query to add an item
import { DynamoDBClient } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient, ScanCommand, QueryCommand } from '@aws-sdk/lib-dynamodb';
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
 * Get all items from Thirukurral DynamoDB tables.
 * Query parameter 'table' can be 'thirukurral_data' or 'adikaram_master'
 * Query parameter 'adikaram' can filter thirukurral_data by adikaram_number
 */
export const getAllItemsHandler = async (event: APIGatewayProxyEvent): Promise<APIGatewayProxyResult> => {
    if (event.httpMethod !== 'GET') {
        throw new Error(`getAllItems only accept GET method, you tried: ${event.httpMethod}`);
    }
    // All log statements are written to CloudWatch
    console.info('received:', event);

    // Get query parameters
    const table = event.queryStringParameters?.table || 'thirukurral_data';
    const adikaramFilter = event.queryStringParameters?.adikaram;

    if (table !== 'thirukurral_data' && table !== 'adikaram_master' && table !== 'paal_table') {
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 400,
            body: JSON.stringify({ 
                message: 'Invalid table parameter. Must be "thirukurral_data", "adikaram_master", or "paal_table"' 
            })
        };
        return errorResponse;
    }

    let tableName: string | undefined;
    if (table === 'thirukurral_data') {
        tableName = thirukurralDataTable;
    } else if (table === 'adikaram_master') {
        tableName = adikaramMasterTable;
    } else if (table === 'paal_table') {
        tableName = paalTable;
    }

    if (!tableName) {
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 500,
            body: JSON.stringify({ message: 'Table configuration not found in environment variables' })
        };
        return errorResponse;
    }

    let items: (ThirukurralData | AdikaramMaster | PaalTableItem)[] = [];
    try {
        // If filtering thirukurral_data by adikaram_number, use GSI query
        if (table === 'thirukurral_data' && adikaramFilter) {
            const queryCommand = new QueryCommand({
                TableName: tableName,
                IndexName: 'AdikaramIndex',
                KeyConditionExpression: 'adikaram_number = :adikaram',
                ExpressionAttributeValues: {
                    ':adikaram': parseInt(adikaramFilter)
                }
            });
            const data = await ddbDocClient.send(queryCommand);
            items = data.Items as ThirukurralData[] || [];
        } else {
            // Regular scan for all items
            const scanCommand = new ScanCommand({
                TableName: tableName
            });
            const data = await ddbDocClient.send(scanCommand);
            items = data.Items as (ThirukurralData | AdikaramMaster | PaalTableItem)[] || [];
        }
    } catch (err) {
        console.log("Error", err);
        const errorResponse: APIGatewayProxyResult = {
            statusCode: 500,
            body: JSON.stringify({ 
                message: 'Failed to retrieve items from database',
                error: (err as Error).message 
            })
        };
        return errorResponse;
    }

    const response: APIGatewayProxyResult = {
        statusCode: 200,
        body: JSON.stringify({
            table: table,
            count: items.length,
            items: items
        })
    };

    // All log statements are written to CloudWatch
    console.info(`response from: ${event.path} statusCode: ${response.statusCode} body: ${response.body}`);
    return response;
};