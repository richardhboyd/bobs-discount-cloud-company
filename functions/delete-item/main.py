from typing import Any
import boto3
import json

dynamo = boto3.client('dynamodb')

def respond(err, res=None):
    return {
        'statusCode': '400' if err else '200',
        'body': err.message if err else json.dumps(res),
        'headers': {
            'Content-Type': 'application/json',
        },
    }

def validate_user(api_key: str) -> str:
    if api_key == "SOME_API_KEY":
        return "bob_test_user"
    else:
        raise Exception("USER NOT FOUND")

def lambda_handler(event, context):
    lookup_key = event['queryStringParameters']['key']
    table_id = event['pathParameters']['databaseId']
    try:
        user_name = validate_user(event['headers']['api_key'])
    except Exception as e:
        return respond(e, {})
    

    response = dynamo.delete_item(
        Key={
            "Key": {'S': lookup_key}
        },
        TableName=f"{user_name}_{table_id}",
        ReturnValues='ALL_OLD'
    )
    attributes = response.get('Attributes')
    return respond(None, [{"key": attributes['Key']['S'], "value": attributes['Value']['S']}])
    

