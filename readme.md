# Casharoo Automated Monitoring Stack 🚀

This repository contains the Infrastructure as Code (IaC) and Configuration as Code (CaC) necessary to deploy a self-healing, Prometheus-based observability stack on AWS EC2.

The entire system—from EC2 instances to dynamic alerts—is provisioned and configured automatically via Terraform and Ansible/SSM.

---

## 🏗️ Architecture and Technologies

The solution uses a three-layer approach:

| Layer | Technology | Purpose |
|:------|:-----------|:--------|
| **Infrastructure (IaC)** | **Terraform** | Provisions all AWS resources (EC2, VPC, IAM roles, S3). |
| **Configuration (CaC)** | **Ansible** via SSM | Installs Docker, manages users, downloads configuration, and sets up the auto-reload service. |
| **Observability Stack** | **Docker Compose** | Deploys Prometheus, Grafana, and Alertmanager on the monitoring server. |
| **Data Collection** | **Node Exporter** | Deployed on application nodes to provide system metrics. |
| **Automation Core** | **Systemd Timer** | Runs the S3 sync/reload script every minute to ensure configurations are always fresh. |

---

## ⚙️ Prerequisites

1. **AWS Account**
2. **Terraform CLI** (v1.0+)
3. **AWS CLI** (Configured and authenticated for the target region: `eu-west-2`)
4. **Local Configuration Files:** Ensure the `config_files/` directory contains all required monitoring templates (e.g., `prometheus.yml`, `docker-compose.yml`, `alertmanager.yml.tpl`, dashboard JSON).

---

## 🚀 Deployment Guide

### Step 1: Initialize and Plan

Navigate to the project root and run Terraform initialization.

```bash
terraform init
terraform plan
```

### Step 2: Apply the Configuration

This step will provision all resources and automatically trigger the Ansible playbook execution via the `null_resource` provisioner.

```bash
terraform apply
```

### Step 3: Access the Monitoring Stack

Once deployment is complete (check the Terraform output for confirmation that the SSM commands finished), you can access the stack using the **Public IP Address** of the Monitoring Server:

| Service | Port | Access URL |
|:--------|:-----|:-----------|
| **Grafana** | `3000` | `http://<Monitoring_Server_IP>:3000` |
| **Prometheus** | `9090` | `http://<Monitoring_Server_IP>:9090` |
| **Alertmanager** | `9093` | `http://<Monitoring_Server_IP>:9093` |

---

## 🔄 How Configuration Updates Work

Configuration changes (dashboard updates, new alert rules) are managed entirely through the S3 bucket:

1. **Update Source Code:** Modify the configuration file (e.g., `config_files/prometheus.rules.yml`) locally.
2. **Upload:** Run `aws s3 cp` to upload the changed file(s) to the S3 bucket.
3. **Automated Reload:** The `monitoring-sync.timer` (runs every 1 minute) detects the checksum change on the EC2 instance and triggers a graceful restart/reload of the affected Docker containers (Prometheus/Alertmanager) automatically.

---

## 📁 Project Structure

```
.
├── main.tf                    # Main Terraform configuration
├── variables.tf               # Terraform variable definitions
├── outputs.tf                 # Terraform outputs
├── config_files/              # Configuration templates
│   ├── prometheus.yml
│   ├── docker-compose.yml
│   ├── alertmanager.yml.tpl
│   └── dashboards/
├── ansible/                   # Ansible playbooks
│   └── playbook.yml
└── README.md
```

---

## 🔒 Security Considerations

- All sensitive credentials are stored in AWS Secrets Manager or SSM Parameter Store
- S3 bucket has encryption at rest enabled
- IAM roles follow the principle of least privilege
- Security groups restrict access to necessary ports only

---

## 🛠️ Troubleshooting

### Check SSM Command Status

```bash
aws ssm list-commands --region eu-west-2
```

### View Docker Container Logs

SSH into the monitoring server and run:

```bash
docker logs prometheus
docker logs grafana
docker logs alertmanager
```

### Verify S3 Sync Service

```bash
systemctl status monitoring-sync.service
systemctl status monitoring-sync.timer
```

---

## 📝 License

This project is licensed under the MIT License.

---

## 👥 Contributors

Maintained by the Casharoo DevOps Team.