output "table_arn" {
    description = "the arn for the table"
    value = aws_dynamodb_table.tables_table.arn
}

output "api_gateway_rest_api_role_arn" {
    description = "the arn for the APIGW REST API Role"
    value = aws_iam_role.apigw_iam_role.arn
}

output "rest_api_endpoint" {
    description = "rest API URL"
    value = aws_api_gateway_stage.example.invoke_url
}
