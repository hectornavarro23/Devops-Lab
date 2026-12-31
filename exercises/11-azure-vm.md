# 11 · Azure con Terraform, parte 2: servidores, monitoreo y automatización (7–9 h)

> Continúa [10](10-azure.md) y repite las tareas de [07](07-terraform.md) en Azure. Escribes todo en `terraform-azure/03-vm-app/` y haces **`terraform destroy` el mismo día**.
>
> Solución: `exercises/solutions/terraform-azure/03-vm-app/`. Cada tarea tiene su archivo (`main.tf`, `bastion.tf`, `monitoring.tf`, `acr.tf`).

### 11.0 Antes de empezar: ¿qué VM gratuita tienes disponible?
La cuenta gratuita incluye 750 horas al mes de tres tamaños durante 12 meses. No todos están disponibles en todas las regiones, y es común que una suscripción nueva los tenga bloqueados en algunas. Compruébalo antes de escribir código:
```bash
for r in eastus2 centralus mexicocentral westus northeurope swedencentral; do
  echo "== $r"
  az vm list-skus -l $r --resource-type virtualMachines --all \
    --query "[?name=='Standard_B2ats_v2'||name=='Standard_B2pts_v2'||name=='Standard_B1s'].{Tamano:name,Bloqueo:restrictions[0].reasonCode}" -o table
done
```
Elige una región donde la columna `Bloqueo` esté vacía y ponla en `location`. Todas las de la lista tienen Bastion Developer (11.3).

| Tamaño | CPU | Nota |
|---|---|---|
| `Standard_B2ats_v2` | 2 vCPU AMD, 1 GB | Default del lab |
| `Standard_B2pts_v2` | 2 vCPU ARM, 1 GB | Necesita una imagen ARM. La solución la elige sola |
| `Standard_B1s` | 1 vCPU, 1 GB | Microsoft la retira en noviembre de 2028 |

Si todas salen con `NotAvailableForSubscription`, prueba más regiones y luego abre un ticket gratuito de tipo *Subscription management* en el portal. No cambies a pago por uso solo por esto.

### 11.1 Una VM Linux en la nube
**Equivale a:** 7.1

**Meta:** crear, proteger y alcanzar un servidor que corre inventory-api.
1. Crea `terraform-azure/03-vm-app/` con `versions.tf` y un `backend.tf` con `key = "03-vm-app.tfstate"`.
2. Variables: `location`, `vm_size`, `my_ip_cidr`, `public_key_path`, `github_repo_url` y `alert_email`. Agrega `validation` para que `vm_size` sea uno de los tres tamaños gratuitos y `my_ip_cidr` termine en `/32`.
3. Recursos, en este orden:
   - `azurerm_resource_group`
   - `azurerm_virtual_network` (`10.20.0.0/16`) y `azurerm_subnet` (`10.20.1.0/24`)
   - `azurerm_network_security_group` y dos `azurerm_network_security_rule`: **SSH (22) solo desde `var.my_ip_cidr`** y HTTP (80) desde `Internet`
   - `azurerm_public_ip` (`Standard`, `Static`)
   - `azurerm_network_interface`, unida al NSG con `azurerm_network_interface_security_group_association`
   - `azurerm_linux_virtual_machine` con Ubuntu 24.04, disco `StandardSSD_LRS` de 30 GB, tu llave SSH y `custom_data` (instala Docker y git, clona tu repo, construye la imagen y la corre con `-p 80:8000`)
   - Outputs: `public_ip`, `health_url`, `ssh_command`, `resource_group`, `vm_name`
4. Córrelo:
   ```bash
   cd terraform-azure/03-vm-app
   cp ../../exercises/solutions/terraform-azure/03-vm-app/terraform.tfvars.example terraform.tfvars   # y edítalo
   terraform init && terraform fmt -check && terraform validate
   terraform plan
   terraform apply
   curl $(terraform output -raw health_url)   # espera 3–5 minutos a que arranque
   $(terraform output -raw ssh_command)       # mira: docker ps, df -h, free -m
   ```
   Si `/health` no responde, entra por SSH y lee `/var/log/cloud-init-output.log`. La VM clona sin contraseña, así que tu repo debe ser **público**.
5. **Limpieza** si paras aquí: `terraform destroy` y `scripts/azure-cleanup-check.sh`.

**Preguntas:** ¿Cuántos recursos creaste aquí contra 7.1, y por qué son más? ¿Qué significa la prioridad 100 en una regla del NSG? Si apagas Linux con `sudo poweroff`, la VM queda *stopped* y **sigue cobrando**: ¿qué hace distinto `az vm deallocate`?

<details><summary>Solución</summary>

`main.tf`, `variables.tf`, `outputs.tf` y `custom_data.sh.tftpl`. Deja fuera el bloque `identity` hasta 11.3.
</details>

### 11.2 Cambia algo y lee el plan
**Equivale a:** 7.2
1. Agrega el tag `Owner = "<tu nombre>"` a la VM. ¿Actualiza o reemplaza?
2. Cambia `custom_data` (por ejemplo, agrega un `echo`). ¿Por qué ahora dice *must be replaced*?
3. Cambia tu IP en `terraform.tfvars`. ¿Qué único recurso cambia?
4. Borra la regla HTTP **en el portal** y corre `plan`. Terraform detecta el *drift* y la repone con `apply`.

### 11.3 Managed identity y una terminal sin puerto 22
**Equivale a:** 7.3

**Meta:** que la VM tenga identidad propia sin llaves, y entrar sin exponer SSH a internet.
1. Agrega `identity { type = "SystemAssigned" }` a la VM. Corre `plan`: ¿actualiza en el mismo recurso? Aplica.
2. Dentro de la VM, pide un token. Nadie te dio una contraseña:
   ```bash
   curl -s -H Metadata:true \
     "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://management.azure.com/" \
     | python3 -c 'import json,sys; t=json.load(sys.stdin); print("expira en", t["expires_in"], "segundos")'
   ```
   El token existe, pero no sirve para nada hasta que le des un rol (11.6).
3. En `bastion.tf` crea un `azurerm_bastion_host` con `sku = "Developer"` y `virtual_network_id`. Es gratis y permite una sesión a la vez. ⚠️ Los demás SKU cobran por hora.
4. Borra la regla `ssh-from-my-ip` y aplica. El comando `ssh` deja de funcionar.
5. Entra de todos modos: portal → tu VM → **Conectar → Bastion**, usuario `azureuser`, *SSH Private Key from Local File*.
6. También puedes ejecutar un comando suelto, sin red ni SSH:
   ```bash
   az vm run-command invoke -g $(terraform output -raw resource_group) -n $(terraform output -raw vm_name) \
     --command-id RunShellScript --scripts "docker ps" --query 'value[0].message' -o tsv
   ```

**Preguntas:** ¿Qué diferencia hay entre una identidad *system-assigned* y una *user-assigned*? ¿Por qué Bastion llega al puerto 22 si borraste la regla? (Pista: mira las reglas por defecto del NSG, `AllowVnetInBound`.)

<details><summary>Solución</summary>

Bloque `identity` en `main.tf`, y `bastion.tf` con `enable_bastion = true`.
</details>

### 11.4 Azure Monitor: alerta por correo
**Equivale a:** 7.4

**Meta:** recibir un correo cuando el CPU pase de 70% durante 5 minutos.
1. En `monitoring.tf`: `azurerm_monitor_action_group` con un `email_receiver` (a quién avisar) y `azurerm_monitor_metric_alert` sobre `Percentage CPU` de `Microsoft.Compute/virtualMachines` (cuándo avisar): promedio, mayor que 70, `window_size = "PT5M"`, `frequency = "PT1M"`.
2. Aplica. Azure te avisa por correo que te agregaron al action group. No hay que confirmar nada, a diferencia de SNS.
3. En la VM, sube el CPU. Con 2 vCPU, un solo `yes` llega apenas a 50%, así que lanza uno por núcleo:
   ```bash
   for i in $(seq $(nproc)); do yes > /dev/null & done
   ```
   Espera de 5 a 10 minutos, revisa **Monitor → Alertas** y tu correo (también spam). Luego `killall yes` y espera el correo de *Resolved*.
4. **Limpieza:** `terraform destroy`.

**Costo:** Azure Monitor incluye 10 series de métricas en alertas y 1,000 correos al mes. Este ejercicio usa una serie.

**Preguntas:** ¿Por qué Azure separa la alerta del action group? ¿Qué hace `auto_mitigate`? Una VM serie B usa créditos de CPU: ¿qué pasa cuando se acaban y en qué se diferencia de una t3 *unlimited*?

<details><summary>Solución</summary>

`monitoring.tf`
</details>

### 11.5 Jenkins → Azure
**Equivale a:** 7.5

**Parte 1, reporte del build.** Guarda en Jenkins tres credenciales de tipo *Secret text*, con los outputs de `02-identity`:

| ID en Jenkins | Output |
|---|---|
| `azure-tenant-id` | `tenant_id` |
| `azure-deployer-client-id` | `jenkins_client_id` |
| `azure-deployer-client-secret` | `jenkins_client_secret` |

Crea un pipeline que corra los tests, genere un HTML con número de build, commit y cantidad de tests, y lo suba a `reports` con la imagen `mcr.microsoft.com/azure-cli`. Después agrega `az group create ...` al stage y mira cómo falla.

**Parte 2, pipeline de infraestructura.** `jenkins-deployer` no puede crear VMs, y así debe ser. Crea otra identidad:
1. En `02-identity` agrega `infra-sp.tf`: `jenkins-infra` con **Contributor** en la suscripción y **Storage Blob Data Contributor** en la cuenta del estado. Con la solución, aplica así:
   ```bash
   terraform apply -var enable_infra_sp=true \
     -var "state_storage_account_id=$(terraform -chdir=../00-bootstrap output -raw state_storage_account_id)"
   ```
2. Guarda `azure-subscription-id`, `azure-infra-client-id` y `azure-infra-client-secret` en Jenkins.
3. Sube `terraform-azure/03-vm-app/` a tu repo, con `backend.tf` y sin `terraform.tfvars`.
4. Crea el pipeline `infra-azure`: **validate → plan → `input` → apply del plan guardado**, con la imagen `hashicorp/terraform` y un parámetro para elegir `apply` o `destroy`. Los valores van en variables `TF_VAR_...`.
5. Al terminar corre `ACTION = destroy`. Después, en `02-identity`, corre `terraform apply` **sin** `-var enable_infra_sp=true`: borra `jenkins-infra` y su secreto.

**Preguntas:** ¿Por qué guardar el plan (`-out`) y aplicar ese archivo? ¿Por qué `jenkins-infra` falla con `enable_acr = true`? (Pista: Contributor no puede asignar roles.) ¿Cómo quitarías el secreto por completo? Busca *workload identity federation* (OIDC): es lo que recomiendan hoy para CI.

<details><summary>Solución</summary>

`exercises/solutions/Jenkinsfile.azure-report`, `exercises/solutions/Jenkinsfile.azure-infra` y `02-identity/infra-sp.tf`.
</details>

### 11.6 Extra: registro de imágenes (ACR)
**Equivale a:** 7.6

⚠️ ACR Basic cuesta aprox. US$0.17 por día. La cuenta gratuita incluye 1 registro **Standard** por 12 meses; fuera de esa oferta, Standard cuesta aprox. US$0.67 por día.
1. En `acr.tf`: `azurerm_container_registry` con `admin_enabled = false`, y un `azurerm_role_assignment` con el rol `AcrPull` para la identidad de la VM. Aplica desde tu laptop.
2. Sube la imagen desde la raíz del repo:
   ```bash
   REG=$(terraform -chdir=terraform-azure/03-vm-app output -raw acr_login_server)
   az acr login --name ${REG%%.*}
   docker build -t $REG/inventory-api:1.0 app/ && docker push $REG/inventory-api:1.0
   ```
   Si tu VM es ARM (`B2pts_v2`), usa `docker buildx build --platform linux/arm64 --push -t $REG/inventory-api:1.0 app/`.
3. En la VM, instala Azure CLI y descarga la imagen con la identidad, sin contraseñas:
   ```bash
   curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
   az login --identity --allow-no-subscriptions
   az acr login --name <registro>
   docker rm -f inventory-api
   docker run -d --name inventory-api --restart always -p 80:8000 <registro>.azurecr.io/inventory-api:1.0
   ```
4. **Limpieza:** `terraform destroy` borra el registro con sus imágenes.

### 11.7 Extra: módulos
**Equivale a:** 7.7

Mueve NSG, IP pública, interfaz y VM a `terraform-azure/modules/web-server` y llámalo desde `03-vm-app`. Usa bloques `moved { from = ... to = ... }` hasta que el plan muestre **No changes**.

### 11.8 Extra: el capstone en Azure
Haz [09](09-capstone.md) cambiando EC2 por la VM, ECR por ACR y el IAM role por la managed identity. Después escribe media página comparando las dos nubes. Es una gran respuesta a "¿has trabajado con más de una nube?".

## ✅ Listo cuando
- `terraform apply` en `03-vm-app` te da una URL que responde, un correo de alerta y una terminal por Bastion.
- `terraform destroy` en `03-vm-app`, `02-identity` y `01-static-website` borra todo, y `scripts/azure-cleanup-check.sh` solo muestra la cuenta `tfstate...`.
- Puedes explicar la tabla de [10](10-azure.md) sin leerla.
- Al terminar el lab, destruye `00-bootstrap` al final. Si no vas a seguir con Azure, cancela también la suscripción en el portal.
