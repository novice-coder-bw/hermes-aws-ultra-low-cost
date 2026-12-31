# EC2 Instance — Hermes Agent
# t4g.small (ARM), no Elastic IP, public subnet
# No IAM instance profile (external API keys only)

resource "aws_instance" "hermes_agent" {
  ami                    = data.aws_ami.ubuntu_24_04.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.hermes_agent.id]

  associate_public_ip_address = true

  key_name = var.key_pair_name != "" ? var.key_pair_name : null

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.volume_size
    delete_on_termination = true
    encrypted             = true

    tags = {
      Name    = "${var.project_name}-root-volume"
      Project = var.project_name
    }
  }

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  # Prevent Terraform from destroying the instance when public IP changes after stop/start
  lifecycle {
    ignore_changes = [associate_public_ip_address]
  }

  tags = {
    Name    = var.project_name
    Project = var.project_name
  }

  depends_on = [
    aws_internet_gateway.igw
  ]
}
