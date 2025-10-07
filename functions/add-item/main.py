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
    event_body = json.loads(event['body'])
    table_id = event['pathParameters']['databaseId']
    try:
        user_name = validate_user(event['headers']['api_key'])
    except Exception as e:
        return respond(e, {})
    
    # Insert Item into table
    response = dynamo.put_item(
        Item={
            "Key": {'S': event_body['key']},
            "Value": {'S': event_body['value']},
        },
        TableName=f"{user_name}_{table_id}",
    )
    
    return respond(None, [{"key": event_body['key'], "value": event_body['value']}])

