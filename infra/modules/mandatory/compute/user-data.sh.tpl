#!/bin/bash
set -euxo pipefail

# Install Node 20 (default in AL2023 dnf repo) + CloudWatch agent (BONUS: log shipping).
dnf install -y nodejs amazon-cloudwatch-agent

# Pull the app artifact (operator uploaded it earlier — see scripts/upload-artifact.sh).
mkdir -p /opt/app
aws s3 cp "s3://${artifact_bucket}/web-app.tgz" /tmp/web-app.tgz
tar -xzf /tmp/web-app.tgz -C /opt/app --strip-components=1
rm -f /tmp/web-app.tgz

# Pull secrets at runtime — values never appear in user-data.
DB_PASSWORD=$(aws secretsmanager get-secret-value --secret-id "${db_secret_arn}" --query SecretString --output text)
SESSION_SECRET=$(aws secretsmanager get-secret-value --secret-id "${app_secret_arn}" --query SecretString --output text)

# Read this instance's identity for the rendered footer (subject VI.1).
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
LOCAL_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/local-ipv4)

cat > /etc/app.env <<EOF
NODE_ENV=production
MYSQL_HOST=${db_endpoint}
MYSQL_PORT=3306
MYSQL_USER=app
MYSQL_PASSWORD=$DB_PASSWORD
MYSQL_DATABASE=todo_app
SESSION_SECRET=$SESSION_SECRET
SERVER_INSTANCE_ID=$INSTANCE_ID
SERVER_LOCAL_IP=$LOCAL_IP
EOF
chmod 600 /etc/app.env

cat > /etc/systemd/system/app.service <<EOF
[Unit]
Description=ft-iac NestJS app
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/app
EnvironmentFile=/etc/app.env
ExecStart=/usr/bin/node dist/main
StandardOutput=append:/var/log/app.log
StandardError=append:/var/log/app.log
Restart=always
RestartSec=5
User=ec2-user
Group=ec2-user

[Install]
WantedBy=multi-user.target
EOF

touch /var/log/app.log && chown ec2-user:ec2-user /var/log/app.log
chown -R ec2-user:ec2-user /opt/app
systemctl daemon-reload
systemctl enable --now app.service

# BONUS: configure CloudWatch agent to ship app + system logs.
cat > /opt/aws/amazon-cloudwatch-agent/etc/cwagent-config.json <<EOF
{
  "agent": { "run_as_user": "root" },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          { "file_path": "/var/log/app.log",       "log_group_name": "${app_log_group_name}", "log_stream_name": "{instance_id}" },
          { "file_path": "/var/log/cloud-init-output.log", "log_group_name": "${app_log_group_name}", "log_stream_name": "{instance_id}-boot" }
        ]
      }
    }
  }
}
EOF
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/cwagent-config.json
