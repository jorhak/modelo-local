# Nombre del Proyecto
variable "project_name" {
  description = "Nombre del proyecto"
  type        = string
  default     = "modelo-local"
}

# Entorno del despliegue
variable "enviroment" {
  description = "Entorno en el que se despliega la infra"
  type        = string
  default     = "DEV"
}

# Usuario
variable "user" {
  description = "Nombre del usuario que lo desplego"
  type        = string
  default     = "SNOW"
}

# CIDR VPC
variable "cidr_vpc" {
  description = "CIDR de la VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# CIDR Subnet
variable "cidr_subnet" {
  description = "CIDR de la Subnet"
  type        = string
  default     = "10.0.1.0/24"
}

# IP validas para ingresar por SSH
variable "ip_available" {
  description = "IP validas para ingresar al servidor por ssh"
  type        = list(string)
}

# Tipo de instancia EC2
variable "instance_type" {
  description = "Tipo de instancia EC2"
  type        = string
  default     = "g6.2xlarge"
}

