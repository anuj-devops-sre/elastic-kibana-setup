output "instance_public_ip" {
  value = aws_instance.elk.public_ip
}

output "kibana_url" {
  value = "http://${aws_instance.elk.public_ip}:5601"
}

output "elasticsearch_url" {
  value = "http://${aws_instance.elk.public_ip}:9200"
}

output "ssh_command" {
  value = "ssh -i your-key.pem ubuntu@${aws_instance.elk.public_ip}"
}
