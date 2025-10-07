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
    print(event)
    name_for_new_table = json.loads(event['body'])['name']
    table_id = event['requestContext']['requestId']
    try:
        user_name = validate_user(event['headers']['api_key'])
    except Exception as e:
        return respond(e, {})
    response = dynamo.put_item(
        Item={
            "username": {'S': user_name},
            "table_id": {'S': table_id},
            "table_name": {'S': name_for_new_table}
        },
        TableName=DATABASE_NAME,
    )
    # tables = dynamo.query(
    #     ExpressionAttributeValues={
    #         ':v1': {
    #             'S': user_name,
    #         },
    #     },
    #     KeyConditionExpression='username = :v1',
    #     TableName=DATABASE_NAME,
    # )
    # tables['Items'] 
    response = dynamo.create_table(
        AttributeDefinitions=[
            {
                'AttributeName': 'Key',
                'AttributeType': 'S',
            }
        ],
        KeySchema=[
            {
                'AttributeName': 'Key',
                'KeyType': 'HASH',
            }
        ],
        ProvisionedThroughput={
            'ReadCapacityUnits': 1,
            'WriteCapacityUnits': 1,
        },
        TableName=f"{user_name}_{table_id}",
    )
    database_object = {
        'name': name_for_new_table,
        'id': table_id
    }
    
    return respond(None, database_object)

