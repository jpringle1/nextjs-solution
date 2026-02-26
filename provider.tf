provider "aws" {
  region                      = "us-east-1"
  secret_key                  = "test"
  access_key                  = "test"
  s3_use_path_style           = false
  skip_requesting_account_id  = true
  skip_credentials_validation = true
  skip_metadata_api_check     = true

  endpoints {
    s3 = "http://s3.localhost.localstack.cloud:4566"
    sns = "http://localhost:4566"
    sqs = "http://localhost:4566"
    lambda = "http://localhost:4566"
    iam    = "http://localhost:4566"
    sts    = "http://localhost:4566"
  }
}
