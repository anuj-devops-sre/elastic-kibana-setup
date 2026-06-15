#!/bin/bash

echo "=== Installing Java ==="
sudo apt-get update
sudo apt-get install -y openjdk-17-jdk

echo "=== Adding Elastic Repository ==="
wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | sudo gpg --dearmor -o /usr/share/keyrings/elasticsearch-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/elasticsearch-keyring.gpg] https://artifacts.elastic.co/packages/8.x/apt stable main" | sudo tee /etc/apt/sources.list.d/elastic-8.x.list
sudo apt-get update

echo "=== Installing Elasticsearch ==="
sudo apt-get install -y elasticsearch

sudo tee /etc/elasticsearch/elasticsearch.yml > /dev/null << ESCFG
cluster.name: elk-cluster
node.name: elk-node-1
network.host: 0.0.0.0
http.port: 9200
discovery.type: single-node
xpack.security.enabled: false
xpack.security.http.ssl.enabled: false
ESCFG

sudo systemctl daemon-reload
sudo systemctl enable elasticsearch
sudo systemctl start elasticsearch

echo "=== Installing Kibana ==="
sudo apt-get install -y kibana

sudo tee /etc/kibana/kibana.yml > /dev/null << KBCFG
server.port: 5601
server.host: "0.0.0.0"
elasticsearch.hosts: ["http://localhost:9200"]
KBCFG

sudo systemctl daemon-reload
sudo systemctl enable kibana
sudo systemctl start kibana

echo "=== Installing Fluentd (td-agent) ==="
curl -fsSL https://toolbelt.treasuredata.com/sh/install-ubuntu-jammy-td-agent4.sh | sh

echo "=== Installing Fluentd Elasticsearch Plugin ==="
sudo td-agent-gem install fluent-plugin-elasticsearch

sudo tee /etc/td-agent/td-agent.conf > /dev/null << FDCFG
<source>
  @type tail
  path /var/log/syslog
  pos_file /var/log/td-agent/syslog.pos
  tag system.syslog
  <parse>
    @type syslog
  </parse>
</source>

<source>
  @type tail
  path /var/log/auth.log
  pos_file /var/log/td-agent/auth.pos
  tag system.auth
  <parse>
    @type syslog
  </parse>
</source>

<match system.**>
  @type elasticsearch
  host localhost
  port 9200
  logstash_format true
  logstash_prefix fluentd
  logstash_dateformat %Y.%m.%d
  include_tag_key true
  tag_key @log_name
  flush_interval 5s
</match>
FDCFG

sudo systemctl daemon-reload
sudo systemctl enable td-agent
sudo systemctl start td-agent

echo ""
echo "=== Verifying Services ==="
sudo systemctl status elasticsearch --no-pager
sudo systemctl status kibana --no-pager
sudo systemctl status td-agent --no-pager

echo ""
echo "Done! Method: Fluentd -> Elasticsearch -> Kibana (no Logstash needed)"
echo "Elasticsearch : http://<public_ip>:9200"
echo "Kibana        : http://<public_ip>:5601"
