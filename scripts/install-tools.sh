#!/usr/bin/env bash
# Installs the tools used by this project on Ubuntu (for example a GitHub Codespace):
# AWS CLI v2, Terraform, Ansible and jq. Safe to run again.
set -euo pipefail

echo "==> Base packages"
sudo apt-get update -y
sudo apt-get install -y unzip curl jq gnupg lsb-release software-properties-common

if ! command -v aws >/dev/null 2>&1; then
  echo "==> AWS CLI v2"
  cd /tmp
  curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip
  unzip -q -o awscliv2.zip
  sudo ./aws/install
  cd - >/dev/null
fi

if ! command -v terraform >/dev/null 2>&1; then
  echo "==> Terraform (HashiCorp apt repository)"
  wget -qO- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor --yes -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
  echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list >/dev/null
  sudo apt-get update -y
  sudo apt-get install -y terraform
fi

if ! command -v ansible >/dev/null 2>&1; then
  echo "==> Ansible"
  sudo apt-get install -y ansible
fi

echo
aws --version
terraform -version | head -1
ansible --version | head -1
jq --version
