provider "aws" {
    region = "ap-south-1"
  
}

resource "aws_s3_bucket" "tf_state"{
    bucket = "satyam-eks-tf-state-2026"

    tags = {
        Name = "satyam-eks-tf-state-2026"}
}

resource "aws_s3_bucket_versioning" "tf_state_versioning" {
    bucket = aws_s3_bucket.tf_state.id
    versioning_configuration {
        status = "Enabled"
    }
}

 resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state_encryption" {
    bucket = aws_s3_bucket.tf_state.id
    rule {
        apply_server_side_encryption_by_default {
            sse_algorithm = "AES256"
        }
    }
 }

 resource "aws_dynamodb_table" "tf_lock" {
    name     = "satyam-eks-lock-table"
    billing_mode = "PAY_PER_REQUEST"
    hash_key = "LockID"

    attribute {
        name = "LockID"
        type = "S"
    }

    tags = {
        Name = "satyam-eks-lock-table"
    }
 }