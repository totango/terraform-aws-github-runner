mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_region" {
    defaults = {
      region = "eu-west-1"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/test"
    }
  }
}

mock_provider "null" {}

variables {
  config = {
    prefix              = "test"
    sqs_job_queues_arns = []
    lambda_s3_bucket    = "lambda-bucket"
    lambda_s3_key       = "webhook.zip"
    api_gw_source_arn   = "arn:aws:execute-api:eu-west-1:123456789012:api-id/*/*/webhook"
    storage_provider = {
      aws = {
        ssm = {}
      }
    }
    github_app_parameters = {
      webhook_secret = {
        name = "/test/webhook-secret"
        arn  = "arn:aws:ssm:eu-west-1:123456789012:parameter/test/webhook-secret"
      }
    }
    ssm_parameter_runner_matcher_config             = []
    ssm_parameter_runner_matcher_config_arn_pattern = "arn:aws:ssm:eu-west-1:123456789012:parameter/test/matcher/*"
  }
}

run "no_publish_policy_without_job_queues" {
  command = plan

  assert {
    condition     = length(aws_iam_role_policy.dispatcher_sqs) == 0
    error_message = "An empty queue list must not create a publish policy, IAM rejects a statement without resources."
  }
}

run "publish_policy_with_a_job_queue" {
  command = plan

  variables {
    config = merge(var.config, {
      sqs_job_queues_arns = ["arn:aws:sqs:eu-west-1:123456789012:test-queue"]
    })
  }

  assert {
    condition     = length(aws_iam_role_policy.dispatcher_sqs) == 1
    error_message = "A job queue must create the publish policy."
  }

  assert {
    condition     = strcontains(aws_iam_role_policy.dispatcher_sqs[0].policy, "arn:aws:sqs:eu-west-1:123456789012:test-queue")
    error_message = "The publish policy must grant the job queue."
  }
}
