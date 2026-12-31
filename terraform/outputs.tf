output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "Public subnet ID"
  value       = aws_subnet.public.id
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.hermes_agent.id
}

output "instance_public_ip" {
  description = "Current public IP (changes on stop/start)"
  value       = aws_instance.hermes_agent.public_ip
}

output "instance_public_dns" {
  description = "Public DNS name"
  value       = aws_instance.hermes_agent.public_dns
}

output "ami_id" {
  description = "AMI used (Ubuntu 24.04 ARM64)"
  value       = data.aws_ami.ubuntu_24_04.id
}

output "hermes_dashboard_url" {
  description = "Hermes dashboard URL (port 8080)"
  value       = "http://${aws_instance.hermes_agent.public_ip}:8080"
}

output "ssh_command" {
  description = "SSH command (update IP after every stop/start)"
  value       = "ssh -i <your-key.pem> ubuntu@${aws_instance.hermes_agent.public_ip}"
}
