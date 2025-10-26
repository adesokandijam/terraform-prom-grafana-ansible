#!/bin/bash
set -e # Exit immediately if any command fails

# --- 1. Variables Injected by Terraform ---
MONITORING_ID="${monitoring_instance_id}"
NODE_IDS_STRING="${node_instance_ids}" # Space-separated IDs
CONFIG_BUCKET="${config_bucket_id}"
AWS_REGION="${AWS_REGION}"
SLACK_WEBHOOK_URL="${SLACK_WEBHOOK_URL}"

echo "--- Provisioner Script Started ---"
echo "Monitoring Server ID: $MONITORING_ID"
echo "Target Node IDs: $NODE_IDS_STRING"
echo "Config Bucket: $CONFIG_BUCKET"
echo "AWS Region: $AWS_REGION"
echo "SLACK_WEBHOOK_URL: $SLACK_WEBHOOK_URL"

# --- 2. Wait for ALL instances to be online in SSM ---
echo "Waiting for all instances ($MONITORING_ID $NODE_IDS_STRING) to be online in SSM..."
INSTANCE_IDS="$MONITORING_ID $NODE_IDS_STRING"

for i in {1..60}; do
    ONLINE="true"
    for INSTANCE_ID in $INSTANCE_IDS; do
        # Check status for each instance ID individually
        STATUS=$(aws ssm describe-instance-information \
            --filters "Key=InstanceIds,Values=$INSTANCE_ID" \
            --region "$AWS_REGION" \
            --query "InstanceInformationList[0].PingStatus" \
            --output text 2>/dev/null || echo "NotFound")
        
        if [ "$STATUS" != "Online" ]; then
            ONLINE="false"
            echo "Instance $INSTANCE_ID is not 'Online' (Status: $STATUS)."
            break # Break inner loop, check again after sleep
        fi
    done
    
    if [ "$ONLINE" = "true" ]; then
        echo "All instances are online in SSM."
        break # Exit outer loop
    fi
    
    if [ $i -eq 60 ]; then
        echo "Error: Timed out waiting for instances to become 'Online' in SSM."
        exit 1
    fi
    
    echo "Waiting... (attempt $i/60)"
    sleep 10
done

# --- 3. Run Monitoring Playbook ---
echo "Running Monitoring Playbook on instances tagged AnsibleGroup=monitoring..."

# Base64 encode the Slack webhook URL to bypass SSM parameter validation
SLACK_WEBHOOK_B64=$(printf "%s" "$SLACK_WEBHOOK_URL" | base64 -w 0)
echo "Slack webhook (base64): $SLACK_WEBHOOK_B64"

# Build the S3 path for monitoring playbook
MONITORING_PLAYBOOK_PATH="https://s3.$AWS_REGION.amazonaws.com/$CONFIG_BUCKET/ansible/"

MONITORING_CMD_ID=$(aws ssm send-command \
    --document-name "AWS-ApplyAnsiblePlaybooks" \
    --targets "Key=tag:AnsibleGroup,Values=monitoring" \
    --region "$AWS_REGION" \
    --parameters "SourceType=S3,SourceInfo='{\"path\":\"$MONITORING_PLAYBOOK_PATH\"}',PlaybookFile='monitoring-playbook.yml',InstallDependencies='True',ExtraVariables='config_bucket=$CONFIG_BUCKET aws_region=$AWS_REGION slack_webhook_url_b64=$SLACK_WEBHOOK_B64',Verbose='-vvv',Check='False'" \
    --output text \
    --query 'Command.CommandId')

echo "Monitoring command ID: $MONITORING_CMD_ID"

# --- 4. Wait for Monitoring Playbook to complete ---
echo "Waiting for monitoring playbook to complete..."
for i in {1..30}; do
    STATUS=$(aws ssm list-command-invocations \
        --command-id "$MONITORING_CMD_ID" \
        --region "$AWS_REGION" \
        --query 'CommandInvocations[0].Status' \
        --output text 2>/dev/null || echo "Pending")
    
    echo "Monitoring playbook status: $STATUS"
    
    if [ "$STATUS" = "Success" ]; then
        echo "Monitoring playbook completed successfully."
        break
    elif [ "$STATUS" = "Failed" ] || [ "$STATUS" = "Cancelled" ] || [ "$STATUS" = "TimedOut" ]; then
        echo "Error: Monitoring playbook failed with status: $STATUS"
        # Get detailed output
        aws ssm get-command-invocation \
            --command-id "$MONITORING_CMD_ID" \
            --instance-id "$MONITORING_ID" \
            --region "$AWS_REGION" \
            --query 'StandardErrorContent' \
            --output text
        exit 1
    fi
    
    if [ $i -eq 30 ]; then
        echo "Warning: Timed out waiting for monitoring playbook (proceeding anyway)"
    fi
    
    sleep 20
done

# --- 5. Run Node Playbook ---
echo "Running Node Playbook on instances tagged AnsibleGroup=nodes..."

# Build the S3 path for node playbook
NODE_PLAYBOOK_PATH="https://s3.$AWS_REGION.amazonaws.com/$CONFIG_BUCKET/ansible/"

NODE_CMD_ID=$(aws ssm send-command \
    --document-name "AWS-ApplyAnsiblePlaybooks" \
    --targets "Key=tag:AnsibleGroup,Values=nodes" \
    --region "$AWS_REGION" \
    --parameters "SourceType=S3,SourceInfo='{\"path\":\"$NODE_PLAYBOOK_PATH\"}',PlaybookFile='node-playbook.yml',InstallDependencies='True',ExtraVariables='config_bucket=$CONFIG_BUCKET aws_region=$AWS_REGION',Verbose='-vvv',Check='False'" \
    --output text \
    --query 'Command.CommandId')

echo "Node command ID: $NODE_CMD_ID"

# --- 6. Wait for Node Playbook to complete ---
echo "Waiting for node playbook to complete..."
for i in {1..30}; do
    # Get status of all invocations for this command
    STATUSES=$(aws ssm list-command-invocations \
        --command-id "$NODE_CMD_ID" \
        --region "$AWS_REGION" \
        --query 'CommandInvocations[*].Status' \
        --output text 2>/dev/null || echo "Pending")
    
    echo "Node playbook statuses: $STATUSES"
    
    # Check if any failed
    if echo "$STATUSES" | grep -q "Failed\|Cancelled\|TimedOut"; then
        echo "Error: One or more node playbooks failed"
        exit 1
    fi
    
    # Check if all succeeded (no InProgress or Pending)
    if ! echo "$STATUSES" | grep -q "InProgress\|Pending"; then
        echo "All node playbooks completed successfully."
        break
    fi
    
    if [ $i -eq 30 ]; then
        echo "Warning: Timed out waiting for node playbooks (proceeding anyway)"
    fi
    
    sleep 20
done

echo "--- Provisioner Script Finished ---"