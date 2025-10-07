import os
from typing import Any
import boto3
import json

from api_key import validate_user

dynamo = boto3.client('dynamodb')

def respond(err, res=None):
    return {
        'statusCode': '400' if err else '200',
        'body': err.message if err else json.dumps(res),
        'headers': {
            'Content-Type': 'application/json',
        },
    }

def lambda_handler(event, context):
    lookup_key = event['queryStringParameters']['key']
    table_id = event['pathParameters']['databaseId']
    try:
        user_name = validate_user(event['headers']['api_key'])
    except Exception as e:
        return respond(e, {})
    

    response = dynamo.get_item(
        Key={
            "Key": {'S': lookup_key}
        },
        TableName=f"{user_name}_{table_id}",
    )
    item = response.get('Item')
    if item:
        return respond(None, [{"key": item['Key']['S'], "value": item['Value']['S']}])
    else:
        return respond(None, [])

