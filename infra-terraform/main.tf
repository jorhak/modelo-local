# Launch Template para la instancia Spot de inferencia local
resource "aws_launch_template" "lt_qwen" {
  name_prefix            = "${var.project_name}-lt-"
  image_id               = local.AMI_ID
  key_name               = aws_key_pair.mi_llave_privada.key_name
  vpc_security_group_ids = [aws_security_group.sg_qwen.id]

  user_data = base64encode(<<-EOF
              #!/bin/bash
              # Cambiar hostname
              hostnamectl set-hostname servidor-qwen
              echo "127.0.0.1 servidor-qwen" >> /etc/hosts

              # Forzar el modo no interactivo para TODO el script
              export DEBIAN_FRONTEND=noninteractive

              # 1. ESPERAR A QUE EL GESTOR DE PAQUETES SE LIBERE
              echo "Esperando a que finalicen las actualizaciones automáticas de Ubuntu..."
              while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 ; do
                sleep 5
              done
              # Intalar Ollama
              curl -fsSL https://ollama.com/install.sh | sh
              # Colocar la hora de Bolivia
              timedatectl set-timezone America/La_Paz
              EOF
  )

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_type           = "gp3"
      volume_size           = 50
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.project_name}-instance-qwen"
      Env  = var.enviroment
      User = var.user
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name = "${var.project_name}-root-vol"
      Env  = var.enviroment
      User = var.user
    }
  }
}

locals {
  fleet_overrides = flatten([
    for az, subnet in aws_subnet.subnet_qwen : [
      {
        subnet_id     = subnet.id
        instance_type = var.instance_type
        priority      = 1
      },
      {
        subnet_id     = subnet.id
        instance_type = "g5.2xlarge"
        priority      = 2
      }
    ]
  ])
}

# EC2 Fleet multi-AZ para lanzar Spot en la primera AZ/tipo con capacidad disponible
resource "aws_ec2_fleet" "fleet_qwen" {
  type                = "instant"
  terminate_instances = true

  launch_template_config {
    launch_template_specification {
      launch_template_id = aws_launch_template.lt_qwen.id
      version            = "$Latest"
    }

    dynamic "override" {
      for_each = local.fleet_overrides
      content {
        subnet_id     = override.value.subnet_id
        instance_type = override.value.instance_type
        priority      = override.value.priority
      }
    }
  }

  target_capacity_specification {
    default_target_capacity_type = "spot"
    total_target_capacity        = 1
  }

  spot_options {
    allocation_strategy            = "price-capacity-optimized"
    instance_interruption_behavior = "terminate"
    min_target_capacity            = 1
    single_availability_zone       = true
    single_instance_type           = true
  }

  tags = {
    Name = "${var.project_name}-fleet-qwen"
    Env  = var.enviroment
    User = var.user
  }
}

# Obtener los datos (AZ, IPs, tipo) de la instancia creada por el Fleet
data "aws_instance" "instance_qwen" {
  instance_id = tolist(aws_ec2_fleet.fleet_qwen.fleet_instance_set[0].instance_ids)[0]
}

# Volumen EBS dedicado para almacenar el modelo (~47 GB) en la misma AZ de la instancia
resource "aws_ebs_volume" "ebs_modelo_qwen" {
  availability_zone = data.aws_instance.instance_qwen.availability_zone
  size              = 100
  type              = "gp3"
  iops              = 3000
  throughput        = 250

  tags = {
    Name = "${var.project_name}-ebs-modelo"
    Env  = var.enviroment
    User = var.user
  }
}

# Adjuntar el volumen EBS a la instancia
resource "aws_volume_attachment" "ebs_modelo_attachment" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.ebs_modelo_qwen.id
  instance_id = data.aws_instance.instance_qwen.id
}
