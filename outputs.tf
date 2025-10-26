output "monitoring_server_id" {
  value = aws_instance.monitoring_server.id
}

output "monitoring_server_url" {
  value = "http://${aws_instance.monitoring_server.public_ip}:3000"
}

output "prometheus_url" {
  value = "http://${aws_instance.monitoring_server.public_ip}:9090"
}

output "node_ids" {
  value = aws_instance.monitored_nodes[*].id
}

output "config_bucket" {
  value = aws_s3_bucket.config_bucket.id
}