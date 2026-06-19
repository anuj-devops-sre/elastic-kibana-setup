# ELK / EFK Stack Setup on AWS EC2

A complete log management and observability stack on AWS EC2 — demonstrated in two deployment models:

1. **Single Node** — one EC2 instance, quick setup for dev/demo
2. **Multi-Node Cluster** — dedicated master + data nodes, production-grade with replicas

Two log shippers supported:
- **Filebeat + Logstash** = ELK stack
- **Fluentd** = EFK stack (no Logstash needed)

---

## Tech Stack

| Tool          | Purpose                                      |
|---------------|----------------------------------------------|
| Terraform     | Provision EC2 + Security Group + EBS volumes |
| AWS EC2       | Host all ELK/EFK services                    |
| Elasticsearch | Store, index, and search logs                |
| Logstash      | Parse and transform logs (ELK only)          |
| Kibana        | Visualize logs, dashboards, ILM management   |
| Filebeat      | Lightweight log shipper (ELK method)         |
| Fluentd       | Flexible log shipper with 500+ plugins (EFK) |

---

## Architecture

    Single Node:
    [ Log Files ] --> Filebeat --> Logstash (5044) --> Elasticsearch (9200) --> Kibana (5601)
    [ Log Files ] --> Fluentd  ----------------------> Elasticsearch (9200) --> Kibana (5601)

    Multi-Node Cluster:
    [ Log Files ] --> Fluentd --> Elasticsearch Master (9200/9300)
                                        |
                          +-------------+-------------+
                          |                           |
                   Data Node 1                  Data Node 2
                   (primary shards)             (replica shards)
                          |
                       Kibana (5601)

---

## Project Structure

    elastic-kibana-setup/
    |-- main.tf                              # Single node EC2 + Security Group + EBS
    |-- variables.tf                         # Input variables
    |-- outputs.tf                           # Public IP, Kibana/ES URLs
    |-- terraform.tfvars                     # Your actual values (fill before apply)
    |
    |-- manual-setup/
    |   |-- install-filebeat.sh              # ELK: Elasticsearch + Logstash + Kibana + Filebeat
    |   |-- install-fluentd.sh              # EFK: Elasticsearch + Kibana + Fluentd
    |
    |-- elasticsearch/
    |   |-- ilm-policy.json                 # Index Lifecycle Management — hot/warm/delete retention
    |
    |-- kibana/
    |   |-- index-pattern.json              # Kibana index pattern (logstash-* or fluentd-*)
    |
    |-- cluster-setup/                      # Production multi-node cluster
    |   |-- terraform/
    |   |   |-- main.tf                     # 3 EC2s (1 master + 2 data) + EBS volumes per node
    |   |   |-- variables.tf
    |   |   |-- outputs.tf
    |   |-- configs/
    |   |   |-- master.yml                  # Elasticsearch master node config (node.roles: master)
    |   |   |-- data-node.yml               # Elasticsearch data node config (node.roles: data, ingest)
    |   |   |-- kibana.yml                  # Kibana pointing to all cluster nodes
    |   |-- install-cluster.sh              # Bootstrap script (NODE_TYPE=master or data)
    |
    |-- README.md

---

## File Purpose — What DevOps/SRE Does With Each File

### Single Node Files

| File | SRE Daily Work |
|------|---------------|
| `main.tf` | New environment chahiye — terraform apply. Instance upgrade karna ho — instance_type change karo |
| `install-filebeat.sh` | New EC2 pe copy karke run karo — poora ELK stack ready. Service fail ho to script se troubleshoot |
| `install-fluentd.sh` | EFK stack deploy karo — Logstash ki zarurat nahi. Kubernetes-friendly setup |
| `elasticsearch/ilm-policy.json` | Disk full alert aaye — retention period change karo (30d to 15d). curl se apply karo |
| `kibana/index-pattern.json` | Naya log index aaya — pattern add karo Kibana me. Dev logs dhundh rahe hain — pattern verify karo |

### Cluster Setup Files

| File | SRE Daily Work |
|------|---------------|
| `cluster-setup/terraform/main.tf` | Cluster provision karo. Naya data node add karna ho — count = 3 karo, terraform apply |
| `cluster-setup/configs/master.yml` | Master node pe deploy karo. discovery.seed_hosts me naya node IP add karo jab cluster expand karo |
| `cluster-setup/configs/data-node.yml` | Har data node pe copy karo — node.name change karo (elk-data-1, elk-data-2). Naya node add karo |
| `cluster-setup/configs/kibana.yml` | elasticsearch.hosts list update karo jab naya node aaye. Kibana disconnect ho to ye file check karo |
| `cluster-setup/install-cluster.sh` | Master pehle deploy karo, phir data nodes. NODE_TYPE=master or data se control hota hai |

---

## Single Node Setup

### Step 1 — Fill terraform.tfvars

    aws_region    = "ap-south-1"
    ami_id        = "ami-0f58b397bc5c1f2e8"
    instance_type = "t3.large"
    key_name      = "your-key-pair-name"
    subnet_id     = "subnet-xxxxxxxxx"
    vpc_id        = "vpc-xxxxxxxxx"

### Step 2 — Provision EC2

    terraform init
    terraform plan
    terraform apply

### Step 3 — Deploy Stack (choose one)

    # Copy scripts to EC2
    scp -i your-key.pem -r manual-setup ubuntu@<instance_public_ip>:~
    ssh -i your-key.pem ubuntu@<instance_public_ip>

    # ELK (Filebeat + Logstash)
    chmod +x manual-setup/install-filebeat.sh && ./manual-setup/install-filebeat.sh

    # EFK (Fluentd, no Logstash)
    chmod +x manual-setup/install-fluentd.sh && ./manual-setup/install-fluentd.sh

### Step 4 — Apply ILM Policy

    curl -X PUT http://localhost:9200/_ilm/policy/elk-policy \
      -H 'Content-Type: application/json' \
      -d @elasticsearch/ilm-policy.json

### Verify Services

    # ELK
    sudo systemctl status elasticsearch kibana logstash filebeat

    # EFK
    sudo systemctl status elasticsearch kibana td-agent

---

## Multi-Node Cluster Setup

### Step 1 — Provision 3 EC2s

    cd cluster-setup/terraform
    terraform init
    terraform apply

    # Note all 3 IPs from output

### Step 2 — Update configs with real IPs

Edit cluster-setup/configs/master.yml and data-node.yml:

    discovery.seed_hosts:
      - <master_private_ip>
      - <data1_private_ip>
      - <data2_private_ip>

### Step 3 — Deploy Master Node First

    scp -i your-key.pem -r cluster-setup ubuntu@<master_ip>:~
    ssh -i your-key.pem ubuntu@<master_ip>
    NODE_TYPE=master ./cluster-setup/install-cluster.sh

### Step 4 — Deploy Data Nodes

    # Data Node 1
    scp -i your-key.pem -r cluster-setup ubuntu@<data1_ip>:~
    ssh -i your-key.pem ubuntu@<data1_ip>
    NODE_TYPE=data ./cluster-setup/install-cluster.sh

    # Data Node 2 (same steps)

### Step 5 — Verify Cluster Health

    curl http://<master_ip>:9200/_cluster/health?pretty
    curl http://<master_ip>:9200/_cat/nodes?v
    curl http://<master_ip>:9200/_cat/shards?v

---

## SRE Operations Reference

### Cluster Health Commands

    # Overall health (green/yellow/red)
    curl localhost:9200/_cluster/health?pretty

    # Node status
    curl localhost:9200/_cat/nodes?v

    # Shard allocation
    curl localhost:9200/_cat/allocation?v

    # Unassigned shards fix
    curl -X POST localhost:9200/_cluster/reroute?retry_failed=true

    # Disk usage per index
    curl localhost:9200/_cat/indices?v&s=store.size:desc

### ILM Policy Apply/Update

    # Apply policy
    curl -X PUT localhost:9200/_ilm/policy/elk-policy \
      -H 'Content-Type: application/json' \
      -d @elasticsearch/ilm-policy.json

    # Check policy status
    curl localhost:9200/_ilm/policy/elk-policy?pretty

### Log Check

    journalctl -u elasticsearch -f
    journalctl -u kibana -f
    journalctl -u td-agent -f

---

## Single Node vs Cluster — When to Use

| Scenario | Single Node | Multi-Node Cluster |
|----------|-------------|-------------------|
| Environment | Dev / Demo | Production |
| Disk full | EBS resize + ILM tighten | Naya data node add karo |
| Node down | Service restart | Cluster self-heal, replicas active |
| Log retention | ilm-policy.json update | Same policy, cluster-wide apply |
| Scale up | Instance type upgrade | Data node count badhao |
| Data safety | No replica (single point of failure) | Replica shards on different nodes |

---

## ELK vs EFK — When to Use

| Feature | Filebeat (ELK) | Fluentd (EFK) |
|---------|---------------|---------------|
| Logstash needed | Yes | No |
| Weight | Lightweight | Heavier but powerful |
| Plugins | Limited | 500+ plugins |
| Kubernetes | Limited | Native Daemonset support |
| Log transformation | Via Logstash | Built-in filters |
| Best for | Simple EC2 log shipping | Complex multi-source routing |

---

## Access

| Service | URL | Login |
|---------|-----|-------|
| Kibana | http://\<ip\>:5601 | - |
| Elasticsearch | http://\<ip\>:9200 | - |

---

## Cleanup

    # Single node
    terraform destroy

    # Cluster
    cd cluster-setup/terraform && terraform destroy

---

## Author

Anuj — DevOps and SRE Engineer
Working with AWS, Kubernetes, Terraform, and Observability stacks in production.

GitHub: https://github.com/anuj-devops-sre
