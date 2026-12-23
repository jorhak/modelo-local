# Configurar tunel SSH
## Configuracion del host
Se deben agregar la IP de la instancia y tambien la llave
```bash
cat << 'EOF' >> ~/.ssh/config

Host ollama-aws
    HostName <IP_PUBLICA_DE_TU_EC2>
    User ubuntu
    IdentityFile ~/.ssh/<TU_LLAVE>.pem
    LocalForward 127.0.0.1:11435 127.0.0.1:11434
    ServerAliveInterval 60
    ServerAliveCountMax 3
EOF
```

```bash
chmod 600 ~/.ssh/config
```
### Configuracion para OpenCode
```bash
cat << 'EOF' >> ~/.config/opencode/opencode.json
{
  "$schema": "https://opencode.ai",
  "provider": {
    "ollama-aws": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama AWS (g6.2xlarge)",
      "options": {
        "baseURL": "http://127.0.0.1:11434/v1",
        "apiKey": "ollama"
      },
      "models": {
        "qwen4:35b-a3b-dflash2-nvfp4": {
          "name": "Qwen 4 (AWS)",
          "tool_call": true,
          "limit": {
            "context": 65536,
            "output": 8192
          }
        }
      }
    }
  },
  "model": "ollama-aws/qwen4:35b-a3b-dflash2-nvfp4"
}
EOF
```
### Configuracion para GentleShell
```bash
mkdir -p ~/.gentle-shell/agent
```

```bash
cat << 'EOF' > ~/.gentle-shell/agent/models.json
{
  "$schema": "https://pi.dev/schemas/models.schema.json",
  "providers": {
    "ollama-aws": {
      "baseUrl": "http://127.0.0.1:11434/v1",
      "api": "openai-completions",
      "apiKey": "ollama",
      "models": [
        {
          "id": "qwen4:35b-a3b-dflash2-nvfp4",
          "name": "QWEN 4 (AWS)",
          "contextWindow": 65536,
          "maxTokens": 8192,
          "input": ["text"],
          "cost": {
            "input": 0,
            "output": 0,
            "cacheRead": 0,
            "cacheWrite": 0
          },
          "compat": {
            "supportsDeveloperRole": false
          }
        }
      ]
    }
  }
}
EOF
```
### (OPCIONAL) Fijarlo por defecto
```bash
nano ~/.gentle-shell/agent/settings.json
```

```bash
{
  "defaultProvider": "ollama-aws",
  "defaultModel": "qwen4:35b-a3b-dflash2-nvfp4"
}
```
## Inicializar tunel en segundo plano
```bash
ssh -fN ollama-aws
```
## Cerrar tunel
```bash
pkill -f "ssh -fN ollama-aws"
```
## Apuntar OpenCode al puerto del tunel
# Obtener IP publica
```bash
curl -4 ifconfig.me
```
# Modificar o agregar IP permitidas para acceder por SSH
```bash
vi terraform.tfvars
```

```bash
ip_available = [
  "166.114.157.120/32",
]
```
# Iniciar proyecto
```bash
terraform init
```
## Validar ficheros
```bash
terraform validate
terraform fmt
```
# Crear infra
```bash
terraform plan --out main-apply.tfapply
terraform apply main-apply.tfapply
```
# Ingesar al servidor
```bash
ssh -i <project_name>-kp.pem ubuntu@<IP_PUBLICA>
```
## Verificar que el servicio este corriendo
```bash
systemctl is-active ollama || ollama serve &
```
## Descargar modelo
```bash
ollama pull qwen4:35b-a3b-dflash2-nvfp4
```
# Verificar
Nos dirigimos al host
```bash
curl localhost:11434/v1
```
# Destruir infra
```bash
terraform plan -destroy --out main-destroy.tfdestroy
terraform apply main-destroy.tfdestroy
```




# Incrementar cuota (Opcion A)
```text
1. Abre la consola de AWS y selecciona la región US East (Ohio) us-east-2  
  arriba a la derecha.                                                       
  2. Busca Service Quotas en el buscador superior.                           
  3. En el menú izquierdo entra en AWS services y selecciona Amazon Elastic  
  Compute Cloud (Amazon EC2).                                                
  4. En el buscador de cuotas busca:                                         
      • All G and VT Spot Instance Requests (código L-3819A6DF) — necesaria  
      para tu instancia Spot g6.2xlarge.                                     
      • (Opcional, por si alguna vez usas On-Demand): Running On-Demand G and
      VT instances (código L-DB2E81BA).                                      
  5. Selecciona la cuota y haz clic en Request increase at account level.    
  6. En Increase quota value, introduce el número de vCPUs (no de            
  instancias): para una g6.2xlarge necesitas al menos 8 (puedes pedir 8 o 16 
  para tener margen).                                                        
  7. Haz clic en Request.
```
# Incrementar cuota (Opcion B)
```text
aws service-quotas request-service-quota-increase \                      
      --region us-east-2 \                                                   
      --service-code ec2 \                                                   
      --quota-code L-3819A6DF \                                              
      --desired-value 8
```
# Incrementar cuota en otra region
```bash
aws service-quotas request-service-quota-increase \
      --region us-east-1 \
      --service-code ec2 \
      --quota-code L-3819A6DF \
      --desired-value 8
```
## Ver si ya fue aprobada
```bash
aws service-quotas list-requested-service-quota-change-history \         
      --region us-east-2 \                                                   
      --service-code ec2
```
# Ver los logs de CloudTrail
Con esto vamos a saber a cuasa porque no podemos aprovisionar nuestra infraestructura
```bash
aws cloudtrail lookup-events \
      --region us-east-1 \
      --lookup-attributes AttributeKey=EventName,AttributeValue=RunInstances \
      --max-results 5 \
      --query 'Events[].CloudTrailEvent' \
      --output json | python3 -c "import sys, json; [print(json.dumps({k:
      json.loads(item).get(k) for k in ('eventTime','errorCode','errorMessage')}, indent=2))  
      for item in json.load(sys.stdin)]"
```
# Eliminar fleet
```bash
terraform state rm aws_ec2_fleet.fleet_qwen
terraform state rm aws_ec2_fleet.fleet_qwen
```
