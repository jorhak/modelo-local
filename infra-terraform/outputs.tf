# =============================================================================
# IPs y detalles de la Instancia Pública
# =============================================================================
output "instancia_publica_ip_publica" {
  value       = data.aws_instance.instance_qwen.public_ip
  description = "Dirección IP pública para conectarte desde el exterior (Internet)"
}

output "instancia_publica_ip_privada" {
  value       = data.aws_instance.instance_qwen.private_ip
  description = "Dirección IP interna de la instancia pública"
}

output "instancia_tipo_y_az" {
  value       = "${data.aws_instance.instance_qwen.instance_type} (${data.aws_instance.instance_qwen.availability_zone})"
  description = "Tipo de instancia y Availability Zone asignados por EC2 Fleet"
}
