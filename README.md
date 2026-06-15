# ELK Stack Setup on AWS EC2

A complete log management and observability stack on AWS EC2 using Terraform (Infrastructure as Code) and manual shell script method.

Two installation methods available - Filebeat or Fluentd as log shipper.

---

## Tech Stack

| Tool          | Purpose                                      |
|---------------|----------------------------------------------|
| Terraform     | Provision EC2 + Security Group               |
| AWS EC2       | Host all ELK services                        |
| Elasticsearch | Store and index logs                         |
| Logstash      | Parse logs (Filebeat method only)            |
| Kibana        | Visualize logs and create dashboards         |
| Filebeat      | Lightweight log shipper (Method 1)           |
| Fluentd       | Advanced log shipper with plugins (Method 2) |

---

## Architecture

    Method 1 - Filebeat:
    [ Log Files ] --> Filebeat --> Logstash (5044) --> Elasticsearch (9200) --> Kibana (5601)

    Method 2 - Fluentd:
    [ Log Files ] --> Fluentd --> Elasticsearch (9200) --> Kibana (5601)

---

## Project Structure

    elastic-kibana-setup/
    |-- main.tf                        # EC2 + Security Group
    |-- variables.tf                   # All input variables
    |-- outputs.tf                     # Public IP, URLs
    |-- terraform.tfvars               # Your actual values (fill before apply)
    |-- manual-setup/
    |   |-- install-filebeat.sh        # ELK with Filebeat + Logstash
    |   |-- install-fluentd.sh         # ELK with Fluentd (no Logstash)
    |-- README.md

---

## Pre-requisites

- AWS CLI installed and configured (aws configure)
- Terraform installed (>= 1.0)
- An existing AWS account with:
  - VPC ID
  - Public Subnet ID
  - EC2 Key Pair
- Recommended EC2 size: t3.large or higher (ELK needs 4GB+ RAM)

---

## Method 1 - Terraform (Recommended)

### Step 1 - Fill terraform.tfvars

    aws_region    = "ap-south-1"
    ami_id        = "ami-0f58b397bc5c1f2e8"
    instance_type = "t3.large"
    key_name      = "your-key-pair-name"
    subnet_id     = "subnet-xxxxxxxxx"
    vpc_id        = "vpc-xxxxxxxxx"

### Step 2 - Init and Apply

    terraform init
    terraform plan
    terraform apply

Note the instance_public_ip from output.

### Step 3 - SSH into EC2

    ssh -i /path/to/your-key.pem ubuntu@<instance_public_ip>

### Step 4 - Copy Scripts to EC2

    scp -i /path/to/your-key.pem manual-setup/install-filebeat.sh ubuntu@<instance_public_ip>:~
    scp -i /path/to/your-key.pem manual-setup/install-fluentd.sh ubuntu@<instance_public_ip>:~

### Step 5a - Run Filebeat Method

    chmod +x install-filebeat.sh
    ./install-filebeat.sh

### Step 5b - Run Fluentd Method

    chmod +x install-fluentd.sh
    ./install-fluentd.sh

---

## Method 2 - Manual (Without Terraform)

Spin up any Ubuntu 22.04 EC2 manually from AWS Console.
Open ports 22, 5601, 9200, 5044 in Security Group, then:

    scp -i /path/to/your-key.pem manual-setup/install-filebeat.sh ubuntu@<instance_public_ip>:~
    scp -i /path/to/your-key.pem manual-setup/install-fluentd.sh ubuntu@<instance_public_ip>:~
    ssh -i /path/to/your-key.pem ubuntu@<instance_public_ip>

    # Choose one:
    chmod +x install-filebeat.sh && ./install-filebeat.sh
    # OR
    chmod +x install-fluentd.sh && ./install-fluentd.sh

---

## Verify Services

    # Filebeat method
    sudo systemctl status elasticsearch
    sudo systemctl status kibana
    sudo systemctl status logstash
    sudo systemctl status filebeat

    # Fluentd method
    sudo systemctl status elasticsearch
    sudo systemctl status kibana
    sudo systemctl status td-agent

All should show: active (running)

---

## Access in Browser

| Service       | URL                                    |
|---------------|----------------------------------------|
| Kibana        | http://<instance_public_ip>:5601       |
| Elasticsearch | http://<instance_public_ip>:9200       |

---

## Verify Elasticsearch

    curl http://localhost:9200

Should return cluster info in JSON.

---

## Filebeat vs Fluentd

| Feature      | Filebeat         | Fluentd              |
|--------------|------------------|----------------------|
| Weight       | Lightweight      | Heavy but powerful   |
| Logstash     | Required         | Not needed           |
| Plugins      | Limited          | 500+ plugins         |
| Kubernetes   | Limited          | Native support       |
| Best for     | Simple EC2 setup | Complex log routing  |

---

## Cleanup

    terraform destroy

---

## Author

Anuj - DevOps and SRE Engineer
Working with AWS, Kubernetes, Terraform, and Observability stacks in production.

GitHub: https://github.com/anuj-devops-sre
