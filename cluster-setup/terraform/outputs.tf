output "master_public_ip" {
  value = aws_instance.elk_master.public_ip
}

output "data_node_ips" {
  value = aws_instance.elk_data[*].public_ip
}

output "kibana_url" {
  value = "http://${aws_instance.elk_master.public_ip}:5601"
}

output "elasticsearch_url" {
  value = "http://${aws_instance.elk_master.public_ip}:9200"
}
