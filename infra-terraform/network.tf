# Crear VPC para Qwen
resource "aws_vpc" "vpc_qwen" {
  cidr_block = var.cidr_vpc
}

locals {
  az_subnets = {
    "us-east-1a" = "10.0.1.0/24"
    "us-east-1b" = "10.0.2.0/24"
    "us-east-1c" = "10.0.3.0/24"
    "us-east-1d" = "10.0.4.0/24"
    "us-east-1f" = "10.0.5.0/24"
  }
}

# Crear Subnets públicas en las 3 AZs para alta disponibilidad Spot
resource "aws_subnet" "subnet_qwen" {
  for_each = local.az_subnets

  vpc_id                  = aws_vpc.vpc_qwen.id
  cidr_block              = each.value
  availability_zone       = each.key
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-subnet-${each.key}"
    Env  = var.enviroment
    User = var.user
  }
}

# Crear IG para Qwen
resource "aws_internet_gateway" "gw_qwen" {
  vpc_id = aws_vpc.vpc_qwen.id

  tags = {
    Name = "${var.project_name}-gw-qwen"
    Env  = var.enviroment
    User = var.user
  }
}

# Crear Route Table
resource "aws_route_table" "rt_qwen" {
  vpc_id = aws_vpc.vpc_qwen.id

  tags = {
    Name = "${var.project_name}-rt-qwen"
    Env  = var.enviroment
    User = var.user
  }
}

# Crear Route para tener salida a internet por GW
resource "aws_route" "r_qwen" {
  route_table_id         = aws_route_table.rt_qwen.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.gw_qwen.id
}

# Crear asociacion de Route Table con cada Subnet
resource "aws_route_table_association" "asociacion_subnet_rt" {
  for_each = aws_subnet.subnet_qwen

  subnet_id      = each.value.id
  route_table_id = aws_route_table.rt_qwen.id
}
