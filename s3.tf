resource "aws_s3_bucket" "config_bucket" {
  bucket_prefix = "sre-demo-configs-"
  force_destroy = true
}

resource "aws_s3_object" "prometheus_yml" {
  bucket = aws_s3_bucket.config_bucket.id
  key    = "prometheus/prometheus.yml"
  source = "config_files/prometheus.yml"
  etag   = filemd5("config_files/prometheus.yml")
}

resource "aws_s3_object" "prometheus_rules" {
  bucket = aws_s3_bucket.config_bucket.id
  key    = "prometheus/rules.yml"
  source = "config_files/prometheus.rules.yml"
  etag   = filemd5("config_files/prometheus.rules.yml")
}

resource "aws_s3_object" "alertmanager_yml" {
  bucket = aws_s3_bucket.config_bucket.id
  key    = "alertmanager/alertmanager.yml.tpl"
  content = templatefile("config_files/alertmanager.yml.tpl", {
    slack_webhook_url = var.slack_webhook_url
  })
  etag = md5(templatefile("config_files/alertmanager.yml.tpl", {
    slack_webhook_url = var.slack_webhook_url
  }))
}

resource "aws_s3_object" "docker_compose_yml" {
  bucket = aws_s3_bucket.config_bucket.id
  key    = "docker-compose.yml"
  source = "config_files/docker-compose.yml"
  etag   = filemd5("config_files/docker-compose.yml")
}

resource "aws_s3_object" "grafana_datasource" {
  bucket = aws_s3_bucket.config_bucket.id
  key    = "grafana/provisioning/datasources/prometheus.yml"
  source = "config_files/grafana_datasource.yml"
  etag   = filemd5("config_files/grafana_datasource.yml")
}

resource "aws_s3_object" "grafana_dashboard_provider" {
  bucket = aws_s3_bucket.config_bucket.id
  key    = "grafana/provisioning/dashboards/default.yml"
  source = "config_files/grafana_dashboard_provider.yml"
  etag   = filemd5("config_files/grafana_dashboard_provider.yml")
}

resource "aws_s3_object" "grafana_dashboard_json" {
  bucket = aws_s3_bucket.config_bucket.id
  key    = "grafana/provisioning/dashboards/casharoo-dashboard.json"
  source = "config_files/cpu-mem-dashboard.json"
  etag   = filemd5("config_files/cpu-mem-dashboard.json")
}



resource "aws_s3_object" "monitoring_playbook" {
  bucket  = aws_s3_bucket.config_bucket.id
  key     = "ansible/monitoring-playbook.yml"
  content = file("${path.module}/ansible/monitoring-playbook.yml")
  etag    = filemd5("${path.module}/ansible/monitoring-playbook.yml")
}

# --- NEW: Upload the Node Playbook ---
resource "aws_s3_object" "node_playbook" {
  bucket  = aws_s3_bucket.config_bucket.id
  key     = "ansible/node-playbook.yml"
  content = file("${path.module}/ansible/node-playbook.yml")
  etag    = filemd5("${path.module}/ansible/node-playbook.yml")
}