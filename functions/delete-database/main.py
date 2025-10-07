import os
from typing import Any
import boto3
import json

from api_key import validate_user

DATABASE_NAME = os.environ.get("TABLE_NAME")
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
    table_id = event['pathParameters']['databaseId']
    try:
        user_name = validate_user(event['headers']['api_key'])
    except Exception as e:
        return respond(e, {})
    
    response = dynamo.get_item(
        Key={
            "username": {'S': user_name},
            "table_id": {'S': table_id}
        },
        TableName=DATABASE_NAME,
    )
    item = response.get('Item')
    if item:
        print(item)
        response = dynamo.delete_table(
            TableName=f"{user_name}_{table_id}",
        )
        response = dynamo.delete_item(
            Key={
                "username": {'S': user_name},
                "table_id": {'S': table_id}
            },
            TableName=DATABASE_NAME,
        )
        return respond(None, {})
    else:
        return respond(Exception("Table not found"), {})
    

    
    

