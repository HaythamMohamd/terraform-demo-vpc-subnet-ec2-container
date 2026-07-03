#!/bin/bash
set -euxo pipefail

sudo yum update -y
sudo yum install -y docker

sudo systemctl enable docker
sudo systemctl start docker

sudo usermod -aG docker ec2-user

sudo docker run -d \
  --name nginx \
  --restart unless-stopped \
  -p 8080:80 \
  nginx:latest