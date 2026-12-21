resource "aws_iam_role" "compute_shutdown" {
  name = "compute-instance-scheduler"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "scheduler.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "compute_shutdown" {
  name = "stop-compute-instance"
  role = aws_iam_role.compute_shutdown.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ec2:StopInstances"]
      Resource = aws_instance.compute.arn
    }]
  })
}

resource "aws_scheduler_schedule" "compute_shutdown" {
  name                         = "compute-instance-nightly-stop"
  schedule_expression          = "cron(0 22 * * ? *)"
  schedule_expression_timezone = "Etc/UTC"
  state                        = "ENABLED"

  flexible_time_window { mode = "OFF" }

  target {
    arn      = "arn:aws:scheduler:::aws-sdk:ec2:stopInstances"
    role_arn = aws_iam_role.compute_shutdown.arn
    input    = jsonencode({ InstanceIds = [aws_instance.compute.id] })
  }
}
