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
    try:
        user_name = validate_user(event['headers']['api_key'])
    except Exception as e:
        return respond(e, {})

    response = dynamo.query(
        ExpressionAttributeValues={
            ':v1': {
                'S': user_name,
            },
        },
        KeyConditionExpression='username = :v1',
        TableName=DATABASE_NAME,
    )
    items = response.get('Items')
    if items:
        tables = {"databases": [{"name": entry["table_name"]["S"], "id": entry["table_id"]["S"]} for entry in items]}
        return respond(None, tables)
    else:
        return respond(None, [])