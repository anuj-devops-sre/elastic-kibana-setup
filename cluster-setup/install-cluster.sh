#!/bin/bash
set -euo pipefail

# Usage:
#   NODE_TYPE=master ./install-cluster.sh
#   NODE_TYPE=data   ./install-cluster.sh

NODE_TYPE="${NODE_TYPE:-master}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Installing Java ==="
sudo apt-get update
sudo apt-get install -y openjdk-17-jdk

echo "=== Adding Elastic Repository ==="
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | sudo gpg --dearmor -o /usr/share/keyrings/elasticsearch-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/elasticsearch-keyring.gpg] https://artifacts.elastic.co/packages/8.x/apt stable main" | sudo tee /etc/apt/sources.list.d/elastic-8.x.list
sudo apt-get update

echo "=== Installing Elasticsearch ==="
sudo apt-get install -y elasticsearch

if [ "$NODE_TYPE" == "master" ]; then
  sudo cp "${SCRIPT_DIR}/configs/master.yml" /etc/elasticsearch/elasticsearch.yml
else
  sudo cp "${SCRIPT_DIR}/configs/data-node.yml" /etc/elasticsearch/elasticsearch.yml
fi

sudo systemctl daemon-reload
sudo systemctl enable elasticsearch
sudo systemctl start elasticsearch

if [ "$NODE_TYPE" == "master" ]; then
  echo "=== Installing Kibana ==="
  sudo apt-get install -y kibana
  sudo cp "${SCRIPT_DIR}/configs/kibana.yml" /etc/kibana/kibana.yml
  sudo systemctl daemon-reload
  sudo systemctl enable kibana
  sudo systemctl start kibana

  echo "=== Installing Fluentd ==="
  curl -fsSL https://toolbelt.treasuredata.com/sh/install-ubuntu-jammy-td-agent4.sh | sh
  sudo td-agent-gem install fluent-plugin-elasticsearch
  sudo systemctl enable td-agent
  sudo systemctl start td-agent
fi

echo "Done. Node type: $NODE_TYPE"
echo "Elasticsearch : http://<this_node_ip>:9200"
if [ "$NODE_TYPE" == "master" ]; then
  echo "Kibana        : http://<master_ip>:5601"
fi
