variable "slack_webhook_url" {
  type        = string
  description = "The Slack Webhook URL for Alertmanager notifications."
  sensitive   = true
}