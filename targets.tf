# --- IAM ROLE AND POLICY FOR NODE INSTANCES (casharoo-app-*) ---

resource "aws_iam_role" "node_role" {
  name = "node-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "ec2.amazonaws.com" }
      },
    ]
  })
}

# 1. FIX: Policy to grant S3 Read-Only access to the config bucket
resource "aws_iam_policy" "node_s3_read_policy" {
  name        = "NodeS3ReadOnlyConfigAccess"
  description = "Grants read-only access to the Ansible configuration bucket for node instances"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowBucketListingAndObjectReading"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetObject"
        ]
        # Use ARN attributes to reference the bucket for policy creation
        Resource = [
          aws_s3_bucket.config_bucket.arn,
          "${aws_s3_bucket.config_bucket.arn}/*"
        ]
      },
    ]
  })
}

# 2. Attach the S3 policy to the node role (Fixes the AccessDenied error)
resource "aws_iam_role_policy_attachment" "node_s3_attach" {
  role       = aws_iam_role.node_role.name
  policy_arn = aws_iam_policy.node_s3_read_policy.arn
}

# 3. Attach the base SSM policy (required for Run Command)
resource "aws_iam_role_policy_attachment" "node_ssm_attach" {
  role       = aws_iam_role.node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "node_profile" {
  name = "node-instance-profile"
  role = aws_iam_role.node_role.name
}

# --- SECURITY GROUP FOR NODE INSTANCES ---

resource "aws_security_group" "node_sg" {
  name        = "node-exporter-sg"
  description = "Allow Node Exporter"
  
  # Allow Prometheus/Monitoring server (monitoring_sg) to access port 9100
  ingress {
    from_port       = 9100
    to_port         = 9100
    protocol        = "tcp"
    security_groups = [aws_security_group.monitoring_sg.id]
  }
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = data.aws_ip_ranges.ec2_instance_connect.cidr_blocks
  }
  
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- EC2 INSTANCE DEFINITION FOR NODE INSTANCES ---

resource "aws_instance" "monitored_nodes" {
  count                  = 2
  ami                    = data.aws_ami.ubuntu_arm64.id
  instance_type          = "t4g.micro"
  vpc_security_group_ids = [aws_security_group.node_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.node_profile.name # Uses the corrected profile

  user_data = <<-EOF
    #!/bin/bash
    set -e
    
    # Install Python, PIP, and unzip needed for Ansible/AWS CLI setup
    apt-get update
    apt-get install -y python3 python3-pip unzip
    
    # Install AWS CLI v2
    curl "https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip" -o "awscliv2.zip"
    unzip awscliv2.zip
    sudo ./aws/install --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli --update
    rm -rf aws awscliv2.zip
    
    # Install Ansible and necessary Python modules
    pip3 install boto3 botocore ansible
    
    # Install community Docker collection for Ansible playbook
    /usr/local/bin/ansible-galaxy collection install amazon.aws community.docker
  EOF

  tags = {
    Name         = "casharoo-app-${count.index + 1}"
    env          = count.index == 0 ? "prod" : "staging"
    AnsibleGroup = "nodes" # Used to target the instance with SSM
  }
}