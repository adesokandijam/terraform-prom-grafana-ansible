# resource "aws_sns_topic" "ssm_failures" {
#   name = "ssm-failure-alerts"
# }

# resource "aws_sns_topic_policy" "ssm_failures_policy" {
#   arn = aws_sns_topic.ssm_failures.arn

#   policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Sid    = "AllowEventBridgeToPublish"
#         Effect = "Allow"
#         Principal = {
#           Service = "events.amazonaws.com"
#         }
#         Action   = "SNS:Publish"
#         Resource = aws_sns_topic.ssm_failures.arn
#       }
#     ]
#   })
# }

# resource "aws_sns_topic_subscription" "ssm_email_alert" {
#   topic_arn = aws_sns_topic.ssm_failures.arn
#   protocol  = "email"
#   endpoint  = "adesokanmajid@gmail.com"
# }

# resource "aws_cloudwatch_event_rule" "ssm_failure_rule" {
#   name = "NotifyOnSsmFailure"

#   event_pattern = jsonencode({
#     "source": ["aws.ssm"],
#     "detail-type": ["EC2 Command Status-change Notification"],
#     "detail": {
#       "status": ["Failed"]
#     }
#   })
# }

# resource "aws_cloudwatch_event_target" "sns_target" {
#   rule = aws_cloudwatch_event_rule.ssm_failure_rule.name
#   arn  = aws_sns_topic.ssm_failures.arn
# }