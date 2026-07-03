# BONUS: chaos engineering via AWS Fault Injection Service.
# Defines an experiment that picks one random EC2 from the ASG and terminates it.
# Trigger from the FIS console (or `aws fis start-experiment`) to verify the ASG self-heals.

resource "aws_iam_role" "fis" {
  name_prefix = "${var.project}-fis-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "fis.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "fis_terminate" {
  name = "terminate-ec2"
  role = aws_iam_role.fis.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ec2:TerminateInstances"]
      Resource = "arn:aws:ec2:*:*:instance/*"
    }]
  })
}

resource "aws_fis_experiment_template" "kill_one_ec2" {
  description = "Terminate one random EC2 from the app ASG"
  role_arn    = aws_iam_role.fis.arn

  action {
    name      = "terminate-instances"
    action_id = "aws:ec2:terminate-instances"

    target {
      key   = "Instances"
      value = "instances"
    }
  }

  target {
    name           = "instances"
    resource_type  = "aws:ec2:instance"
    selection_mode = "COUNT(1)"

    resource_tag {
      key   = "aws:autoscaling:groupName"
      value = var.asg_name
    }

    filter {
      path   = "State.Name"
      values = ["running"]
    }
  }

  stop_condition {
    source = "none"
  }

  tags = {
    Name = "${var.project}-kill-one-ec2"
  }
}
