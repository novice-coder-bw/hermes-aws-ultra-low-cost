output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.hermes.id
}

output "elastic_ip" {
  description = "Stable public IP (Elastic IP)"
  value       = aws_eip.hermes.public_ip
}

output "ssh_command" {
  description = "Ready-to-use SSH command"
  value       = "ssh -i ~/.ssh/<your-key>.pem ubuntu@${aws_eip.hermes.public_ip}"
}

output "hermes_ui" {
  description = "Hermes dashboard URL"
  value       = "http://${aws_eip.hermes.public_ip}:8080"
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "ami_id" {
  description = "AMI ID used for the instance"
  value       = data.aws_ami.ubuntu.id
}
