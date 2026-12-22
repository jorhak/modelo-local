# Creamos Security Group
resource "aws_security_group" "sg_qwen" {
  name        = "qwen-security-group"
  description = "Security Gruop para mis instancias Qwen"
  vpc_id      = aws_vpc.vpc_qwen.id

  tags = {
    Name = "${var.project_name}-sg-qwen"
    Env  = var.enviroment
    User = var.user
  }
}

# Crear regla de salida
resource "aws_vpc_security_group_egress_rule" "sge_qwen_salida" {
  security_group_id = aws_security_group.sg_qwen.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Habilitar puerto SSH
resource "aws_vpc_security_group_ingress_rule" "sgi_ssh_qwen_entrada" {
  for_each = toset(var.ip_available)

  security_group_id = aws_security_group.sg_qwen.id
  cidr_ipv4         = each.value
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22

  tags = {
    Name = "${var.project_name}-sgi-ssh-qwen"
    Env  = "${var.enviroment}"
    User = "${var.user}"
  }
}
