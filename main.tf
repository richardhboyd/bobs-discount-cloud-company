provider "aws" {
  region  = "us-east-1"
  profile = "bobs"
}

locals {
  # Read the content of the YAML file
  yaml_content = templatefile(
    "${path.module}/apigateway.yaml",
    {
      listDatabasesFunctionInvocationArn = aws_lambda_function.list_databases_lambda_function.invoke_arn, 
      addDatabaseItemFunctionInvocationArn = aws_lambda_function.add_database_item_lambda_function.invoke_arn,
      getDatabaseItemFunctionInvocationArn = aws_lambda_function.get_database_item_lambda_function.invoke_arn,
      deleteDatabaseItemFunctionInvocationArn = aws_lambda_function.delete_database_item_lambda_function.invoke_arn,
      createDatabasesFunctionInvocationArn = aws_lambda_function.create_database_lambda_function.invoke_arn,
      deleteDatabasesFunctionInvocationArn = aws_lambda_function.delete_database_lambda_function.invoke_arn,
      apigwExectionRole = aws_iam_role.apigw_iam_role.arn
    }
  )
  # Decode the YAML content into a Terraform data structure
  config_data = yamldecode(local.yaml_content)
  # Re-encode the content into a JSON blob
  json_config_data = jsonencode(local.config_data)
}

resource "aws_dynamodb_table" "tables_table" {
  name           = "TablesTable"
  billing_mode   = "PROVISIONED"
  read_capacity  = 1
  write_capacity = 1
  hash_key       = var.hash_key
  range_key      = var.range_key

  attribute {
    name = var.hash_key
    type = "S"
  }

  attribute {
    name = var.range_key
    type = "S"
  }
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

data "aws_iam_policy_document" "apigw_assume_role" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["apigateway.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

# Create a Policy document that is later added to a policy
data "aws_iam_policy_document" "create_database_policy_document" {
  statement {
    effect = "Allow"
    actions = ["dynamodb:PutItem"]
    resources = [aws_dynamodb_table.tables_table.arn]
  }
  statement {
    effect = "Allow"
    actions = ["dynamodb:CreateTable"]
    resources = [
      "arn:aws:dynamodb:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*",
    ]
  }
}

# Create an IAM Policy that references an existing policy document
resource "aws_iam_policy" "create_database_policy" {
  name        = "create-database-policy"
  description = "IAM Policy used by the CreateDatabase endpoint of the API"
  policy      = data.aws_iam_policy_document.create_database_policy_document.json
}

# Create an IAM Policy with a Policy Document 'hardcoded' inline
resource "aws_iam_policy" "delete_database_policy" {
  name        = "delete-database-policy"
  path        = "/"
  description = "IAM Policy used by the DeleteDatabase endpoint of the API"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "dynamodb:DeleteTable",
        ]
        Effect   = "Allow"
        Resource = "arn:aws:dynamodb:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"
      },
      {
        Action = [
          "dynamodb:DeleteItem",
          "dynamodb:GetItem",
        ]
        Effect   = "Allow"
        Resource = aws_dynamodb_table.tables_table.arn
      },
    ]
  })
}

resource "aws_iam_policy" "list_databases_policy" {
  name        = "list-databases-policy"
  path        = "/"
  description = "IAM Policy used by the ListDatabases endpoint of the API"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "dynamodb:Query",
        ]
        Effect   = "Allow"
        Resource = aws_dynamodb_table.tables_table.arn
      },
    ]
  })
}

resource "aws_iam_policy" "add_database_item_policy" {
  name        = "add-database-item-policy"
  path        = "/"
  description = "IAM Policy used by the AddItem endpoint of the API"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "dynamodb:PutItem",
        ]
        Effect   = "Allow"
        Resource = "arn:aws:dynamodb:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"
      },
    ]
  })
}

resource "aws_iam_policy" "get_database_item_policy" {
  name        = "get-database-item-policy"
  path        = "/"
  description = "IAM Policy used by the GetItem endpoint of the API"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "dynamodb:GetItem",
        ]
        Effect   = "Allow"
        Resource = "arn:aws:dynamodb:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"
      },
    ]
  })
}

resource "aws_iam_policy" "delete_database_item_policy" {
  name        = "delete-database-item-policy"
  path        = "/"
  description = "IAM Policy used by the DeleteItem endpoint of the API"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "dynamodb:DeleteItem",
        ]
        Effect   = "Allow"
        Resource = "arn:aws:dynamodb:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:*"
      },
    ]
  })
}

resource "aws_iam_policy" "api_gateway_invoke_lambda_function" {
  name        = "invoke-lambda-function"
  path        = "/"
  description = "IAM Policy used by API Gateway to invoke Lambda Function"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "lambda:InvokeFunction",
        ]
        Effect   = "Allow"
        Resource = [
          aws_lambda_function.create_database_lambda_function.arn,
          aws_lambda_function.delete_database_lambda_function.arn,
          aws_lambda_function.list_databases_lambda_function.arn,
          aws_lambda_function.add_database_item_lambda_function.arn,
          aws_lambda_function.get_database_item_lambda_function.arn,
          aws_lambda_function.delete_database_item_lambda_function.arn,
        ]
      },
    ]
  })
}

resource "aws_iam_role" "create_database_iam_role" {
  name               = "create_database_lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role" "delete_database_iam_role" {
  name               = "delete_database_lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role" "list_databases_iam_role" {
  name               = "list_databases_lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role" "add_database_item_iam_role" {
  name               = "add_database_item_lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role" "get_database_item_iam_role" {
  name               = "get_database_item_lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role" "delete_database_item_iam_role" {
  name               = "delete_database_item_lambda_execution_role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role" "apigw_iam_role" {
  name               = "api_gateway_execution_role"
  assume_role_policy = data.aws_iam_policy_document.apigw_assume_role.json
}

# Attachment of IAM Policies to IAM Roles
resource "aws_iam_role_policy_attachment" "create_database_policy_attachment" {
  role       = aws_iam_role.create_database_iam_role.name
  policy_arn = aws_iam_policy.create_database_policy.arn
}

resource "aws_iam_role_policy_attachment" "delete_database_policy_attachment" {
  role       = aws_iam_role.delete_database_iam_role.name
  policy_arn = aws_iam_policy.delete_database_policy.arn
}

resource "aws_iam_role_policy_attachment" "list_databases_policy_attachment" {
  role       = aws_iam_role.list_databases_iam_role.name
  policy_arn = aws_iam_policy.list_databases_policy.arn
}

resource "aws_iam_role_policy_attachment" "add_database_item_policy_attachment" {
  role       = aws_iam_role.add_database_item_iam_role.name
  policy_arn = aws_iam_policy.add_database_item_policy.arn
}

resource "aws_iam_role_policy_attachment" "get_database_item_policy_attachment" {
  role       = aws_iam_role.get_database_item_iam_role.name
  policy_arn = aws_iam_policy.get_database_item_policy.arn
}

resource "aws_iam_role_policy_attachment" "delete_database_item_policy_attachment" {
  role       = aws_iam_role.delete_database_item_iam_role.name
  policy_arn = aws_iam_policy.delete_database_item_policy.arn
}

resource "aws_iam_role_policy_attachment" "apigw_execution_role_policy_attachment" {
  role       = aws_iam_role.apigw_iam_role.name
  policy_arn = aws_iam_policy.api_gateway_invoke_lambda_function.arn
}

# Package the Lambda function code
data "archive_file" "create_database" {
  type        = "zip"
  output_path = "${path.module}/build/create-database-function.zip"
  source {
    content  = file("${path.module}/functions/create-database/main.py")
    filename = "main.py"
  }
  source {
    content  = file("${path.module}/functions/utils/api_key.py")
    filename = "api_key.py"
  }
}

data "archive_file" "delete_database" {
  type        = "zip"
  output_path = "${path.module}/build/delete-database-function.zip"
  source {
    content  = file("${path.module}/functions/delete-database/main.py")
    filename = "main.py"
  }
  source {
    content  = file("${path.module}/functions/utils/api_key.py")
    filename = "api_key.py"
  }
}

data "archive_file" "list_databases" {
  type        = "zip"
  output_path = "${path.module}/build/list-databases-function.zip"
  source {
    content  = file("${path.module}/functions/list-databases/main.py")
    filename = "main.py"
  }
  source {
    content  = file("${path.module}/functions/utils/api_key.py")
    filename = "api_key.py"
  }
}

data "archive_file" "add_database_item" {
  type        = "zip"
  output_path = "${path.module}/build/add-item-function.zip"
  source {
    content  = file("${path.module}/functions/add-item/main.py")
    filename = "main.py"
  }
  source {
    content  = file("${path.module}/functions/utils/api_key.py")
    filename = "api_key.py"
  }
}

data "archive_file" "get_database_item" {
  type        = "zip"
  output_path = "${path.module}/build/get-item-function.zip"
  source {
    content  = file("${path.module}/functions/get-item/main.py")
    filename = "main.py"
  }
  source {
    content  = file("${path.module}/functions/utils/api_key.py")
    filename = "api_key.py"
  }
}

###############################################################################
## Leave this to be changed during demo
data "archive_file" "delete_database_item" {
  type        = "zip"
  source_file = "${path.module}/functions/delete-item/main.py"
  output_path = "${path.module}/build/delete-item-function.zip"
}
## Leave this to be changed during demo
###############################################################################


resource "aws_lambda_function" "create_database_lambda_function" {
  filename         = data.archive_file.create_database.output_path
  function_name    = "create_database_lambda_function"
  role             = aws_iam_role.create_database_iam_role.arn
  handler          = "main.lambda_handler"
  source_code_hash = data.archive_file.create_database.output_base64sha256

  runtime = "python3.13"

  environment {
    variables = {
      ENVIRONMENT = "production"
      LOG_LEVEL   = "info"
      TABLE_NAME  = aws_dynamodb_table.tables_table.name
    }
  }

  tags = {
    Environment = "production"
    Application = "example"
  }
}

resource "aws_lambda_function" "delete_database_lambda_function" {
  filename         = data.archive_file.delete_database.output_path
  function_name    = "delete_database_lambda_function"
  role             = aws_iam_role.delete_database_iam_role.arn
  handler          = "main.lambda_handler"
  source_code_hash = data.archive_file.delete_database.output_base64sha256

  runtime = "python3.13"

  environment {
    variables = {
      ENVIRONMENT = "production"
      LOG_LEVEL   = "info"
      TABLE_NAME  = aws_dynamodb_table.tables_table.name
    }
  }

  tags = {
    Environment = "production"
    Application = "example"
  }
}

resource "aws_lambda_function" "list_databases_lambda_function" {
  filename         = data.archive_file.list_databases.output_path
  function_name    = "list_databases_lambda_function"
  role             = aws_iam_role.list_databases_iam_role.arn
  handler          = "main.lambda_handler"
  source_code_hash = data.archive_file.list_databases.output_base64sha256

  runtime = "python3.13"

  environment {
    variables = {
      ENVIRONMENT = "production"
      LOG_LEVEL   = "info"
      TABLE_NAME  = aws_dynamodb_table.tables_table.name
    }
  }

  tags = {
    Environment = "production"
    Application = "example"
  }
}

resource "aws_lambda_function" "add_database_item_lambda_function" {
  filename         = data.archive_file.add_database_item.output_path
  function_name    = "add_database_item_lambda_function"
  role             = aws_iam_role.add_database_item_iam_role.arn
  handler          = "main.lambda_handler"
  source_code_hash = data.archive_file.add_database_item.output_base64sha256

  runtime = "python3.13"

  environment {
    variables = {
      ENVIRONMENT = "production"
      LOG_LEVEL   = "info"
      TABLE_NAME  = aws_dynamodb_table.tables_table.name
    }
  }

  tags = {
    Environment = "production"
    Application = "example"
  }
}

resource "aws_lambda_function" "get_database_item_lambda_function" {
  filename         = data.archive_file.get_database_item.output_path
  function_name    = "get_database_item_lambda_function"
  role             = aws_iam_role.get_database_item_iam_role.arn
  handler          = "main.lambda_handler"
  source_code_hash = data.archive_file.get_database_item.output_base64sha256

  runtime = "python3.13"

  tags = {
    Environment = "production"
    Application = "example"
  }
}

resource "aws_lambda_function" "delete_database_item_lambda_function" {
  filename         = data.archive_file.delete_database_item.output_path
  function_name    = "delete_database_item_lambda_function"
  role             = aws_iam_role.delete_database_item_iam_role.arn
  handler          = "main.lambda_handler"
  source_code_hash = data.archive_file.delete_database_item.output_base64sha256

  runtime = "python3.13"

  tags = {
    Environment = "production"
    Application = "example"
  }
}