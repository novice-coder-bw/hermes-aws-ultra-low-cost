# Compute + Elastic IP

resource "aws_instance" "hermes" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.hermes.id]
  key_name               = var.key_pair_name

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.volume_size
    delete_on_termination = true
    encrypted             = true

    tags = {
      Name    = "${var.project_name}-root"
      Project = var.project_name
    }
  }

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  tags = {
    Name    = var.project_name
    Project = var.project_name
  }

  depends_on = [aws_internet_gateway.main]
}

# Stable public IP — does not change on stop/start
resource "aws_eip" "hermes" {
  domain = "vpc"

  tags = {
    Name    = "${var.project_name}-eip"
    Project = var.project_name
  }

  depends_on = [aws_internet_gateway.main]
}

resource "aws_eip_association" "hermes" {
  instance_id   = aws_instance.hermes.id
  allocation_id = aws_eip.hermes.id
}
