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

echo "=== Installing Logstash ==="
sudo apt-get install -y logstash

sudo tee /etc/logstash/conf.d/syslog.conf > /dev/null << LSCFG
input {
  beats {
    port => 5044
  }
}
filter {
  if [type] == "syslog" {
    grok {
      match => { "message" => "%{SYSLOGTIMESTAMP:syslog_timestamp} %{SYSLOGHOST:syslog_hostname} %{DATA:syslog_program}: %{GREEDYDATA:syslog_message}" }
    }
  }
}
output {
  elasticsearch {
    hosts => ["http://localhost:9200"]
    index => "logstash-%{+YYYY.MM.dd}"
  }
}
LSCFG

sudo systemctl daemon-reload
sudo systemctl enable logstash
sudo systemctl start logstash

echo "=== Installing Filebeat ==="
sudo apt-get install -y filebeat

sudo tee /etc/filebeat/filebeat.yml > /dev/null << FBCFG
filebeat.inputs:
  - type: log
    enabled: true
    paths:
      - /var/log/syslog
      - /var/log/auth.log
output.logstash:
  hosts: ["localhost:5044"]
logging.level: info
FBCFG

sudo systemctl daemon-reload
sudo systemctl enable filebeat
sudo systemctl start filebeat

echo ""
echo "=== Verifying Services ==="
sudo systemctl status elasticsearch --no-pager
sudo systemctl status kibana --no-pager
sudo systemctl status logstash --no-pager
sudo systemctl status filebeat --no-pager

echo ""
echo "Done! Method: Filebeat -> Logstash -> Elasticsearch -> Kibana"
echo "Elasticsearch : http://<public_ip>:9200"
echo "Kibana        : http://<public_ip>:5601"
