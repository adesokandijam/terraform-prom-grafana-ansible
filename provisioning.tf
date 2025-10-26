resource "null_resource" "ansible_provisioning" {
  depends_on = [
    aws_instance.monitoring_server,
    aws_instance.monitored_nodes
  ]

  triggers = {
    monitoring_playbook_hash     = filemd5("${path.module}/ansible/monitoring-playbook.yml")
    node_playbook_hash     = filemd5("${path.module}/ansible/node-playbook.yml")
    monitoring_id     = aws_instance.monitoring_server.id
    nodes_ids         = join(",", aws_instance.monitored_nodes[*].id)
    provisioner_hash  = md5(templatefile("${path.module}/provisioner.sh", {
      monitoring_instance_id = aws_instance.monitoring_server.id
      node_instance_ids      = join(" ", aws_instance.monitored_nodes[*].id)
      config_bucket_id       = aws_s3_bucket.config_bucket.id # <-- Corrected
      AWS_REGION = "eu-west-2"
      SLACK_WEBHOOK_URL      = var.slack_webhook_url
    }))
    
  }

  provisioner "local-exec" {
    command = templatefile("${path.module}/provisioner.sh", {
      monitoring_instance_id = aws_instance.monitoring_server.id
      node_instance_ids      = join(" ", aws_instance.monitored_nodes[*].id)
      config_bucket_id       = aws_s3_bucket.config_bucket.id # <-- Corrected
      AWS_REGION = "eu-west-2"
      SLACK_WEBHOOK_URL      = var.slack_webhook_url
    })
  }
}