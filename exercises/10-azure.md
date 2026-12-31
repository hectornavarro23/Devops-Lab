# 10 · Azure con Terraform, parte 1: bases (6–8 h)

> **Cómo funciona este módulo:** repites las tareas de [06](06-aws.md) en Azure. Todo se escribe en **Terraform**, se planea, se aplica, se comprueba y se destruye. Tu código va en `terraform-azure/<stack>/` y las soluciones están en `exercises/solutions/terraform-azure/`. Intenta 15–20 minutos antes de mirar.
>
> No necesitas haber terminado 06 y 07, pero si ya hiciste la tarea equivalente vas a ir mucho más rápido.

## AWS y Azure, lado a lado
| Tarea | AWS (06–07) | Azure (10–11) | Diferencia que preguntan en entrevistas |
|---|---|---|---|
| Alertas de gasto | AWS Budgets | Cost Management budget | Los dos **avisan, no apagan nada** |
| Contenedor de recursos | (no existe igual) | **Resource group** | Borras el grupo y se borra todo lo que tiene dentro |
| Archivos y sitio estático | S3 | Storage account + contenedor `$web` | La cuenta agrupa contenedores; su nombre es único en todo Azure |
| Permisos | IAM policy + user/group | **Rol + identidad + alcance** (RBAC) | Azure separa permisos de administración y permisos de datos |
| Identidad para CI | IAM user + access key | Service principal + secreto | El secreto de Azure tiene fecha de caducidad |
| Estado remoto | S3 + `use_lockfile` | Blob storage | Azure bloquea el estado solo, con un *lease* del blob |
| Servidor | EC2 | Virtual Machine | En Azure escribes tú la red completa |
| Firewall | Security group | NSG | El NSG tiene **prioridades** y reglas de negar |
| Permisos del servidor | Role + instance profile | **Managed identity** | Ninguno guarda llaves en el servidor |
| Terminal sin abrir SSH | Session Manager | Bastion Developer / Run Command | |
| Alarma de CPU | CloudWatch + SNS | Azure Monitor alert + action group | El correo de Azure no necesita confirmación |
| Registro de imágenes | ECR | ACR | ECR cobra por GB; ACR cobra por día |

> ## ⚠️ Lee esto antes de tocar Azure
> - **Cuenta gratuita:** US$200 de crédito por 30 días, más algunos servicios gratis por 12 meses. Microsoft dice que no te cobra a menos que tú cambies a *pago por uso*. Si no cambias, a los 30 días (o al acabarse el crédito) se desactivan tus servicios. Reglas vigentes: https://azure.microsoft.com/pricing/purchase-options/azure-account
> - **Empieza cuando tengas tiempo.** El crédito dura 30 días desde el registro, así que crea la cuenta cuando vayas a hacer los módulos 10 y 11 seguidos.
> - **Si ya usas pago por uso, no hay tope de gasto.** El presupuesto solo manda correos.
> - **Cada tarea termina con `terraform destroy`, el mismo día.**
> - Cobran aunque no los uses: IP pública (aprox. US$0.005/h), discos, ACR (Basic, aprox. US$0.17/día), y sobre todo **NAT Gateway, Load Balancer, Bastion Basic/Standard y AKS con nodos**. El lab no usa los de esta última lista.
> - Nunca subas a Git secretos, `terraform.tfvars` ni `*.tfstate` (el `.gitignore` ya los bloquea).

### 10.0 Cuenta y herramientas (la única parte manual)
1. Crea tu cuenta en https://azure.microsoft.com/free. Pide tarjeta para verificar tu identidad.
2. Activa **MFA**. Azure la exige para crear, cambiar o borrar recursos con Azure CLI y Terraform cuando entras con tu usuario.
3. Instala Azure CLI en WSL Ubuntu ([guía oficial](https://learn.microsoft.com/cli/azure/install-azure-cli-linux)) y entra:
   ```bash
   curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
   az login                      # si no abre el navegador: az login --use-device-code
   az account show -o table      # ¿es la suscripción correcta?
   ```
4. El provider de Azure necesita saber en qué suscripción trabajar:
   ```bash
   echo 'export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)' >> ~/.bashrc
   source ~/.bashrc && echo $ARM_SUBSCRIPTION_ID
   ```
5. Comprueba `terraform version` (1.11 o más nuevo).

**Pregunta:** en AWS creaste un access key para `lab-admin`. Aquí no creaste ninguna llave. ¿Con qué credenciales trabaja Terraform?

### 10.1 Tu primer stack: alerta de presupuesto (`terraform-azure/00-bootstrap`)
**Equivale a:** 6.1

**Meta:** antes de crear algo que cobre, tener la alerta de gasto en código.
1. Crea `terraform-azure/00-bootstrap/` con:
   - `versions.tf`: providers `hashicorp/azurerm` `~> 5.16` y `hashicorp/random` `~> 3.9`. En `provider "azurerm"` son obligatorios el bloque `features {}` y, en una suscripción nueva, la lista `resource_providers_to_register`.
   - `variables.tf`: `location` (default `eastus2`), `alert_email` y `monthly_budget` (default `5`).
   - `main.tf`: `data "azurerm_subscription" "current"` y un `azurerm_consumption_budget_subscription` con tres `notification`: 1% real (avisa casi con el primer centavo), 80% real y 100% pronosticado.
   - `terraform.tfvars` con tu correo.
2. Corre el ciclo de siempre:
   ```bash
   cd terraform-azure/00-bootstrap
   terraform init
   terraform fmt && terraform validate
   terraform plan
   terraform apply     # la primera vez tarda unos minutos registrando servicios
   ```
3. Búscalo en el portal: **Cost Management → Presupuestos**.
4. **No destruyas este stack** hasta terminar el lab.

**Ten en cuenta:**
- El monto está en la **moneda de tu cuenta**. Si te facturan en pesos, `5` son 5 pesos: ajusta `monthly_budget`.
- Los datos de costo tardan de 8 a 24 horas (hasta 72 en pago por uso) y el presupuesto se revisa una vez al día. No es una alarma en tiempo real.
- En una suscripción nueva, Cost Management puede tardar hasta 48 horas en funcionar. Algunas suscripciones Free Trial rechazan los presupuestos con el mensaje *"not supported for this account"*. En ese caso pon `enable_budget = false` (está en la solución) y sigue: mientras no cambies a pago por uso, Microsoft no te cobra.

**Preguntas:** ¿Por qué `start_date` tiene que ser el primer día del mes? ¿Qué pasaría el mes siguiente sin `ignore_changes`? Si el presupuesto llega a 100%, ¿se apagan tus VMs?

<details><summary>Pista: MissingSubscriptionRegistration</summary>

Desde la versión 5.0, `azurerm` ya no registra servicios por su cuenta. Un tutorial viejo no te lo va a decir. Registra lo que usa el lab: Compute, Consumption, ContainerRegistry, Insights, ManagedIdentity, Network y Storage. Es un registro por suscripción, así que basta con hacerlo en este stack. No tiene costo.
</details>

<details><summary>Solución</summary>

`exercises/solutions/terraform-azure/00-bootstrap/`. Todo lo que está debajo de "10.4" en `main.tf`, junto con `outputs.tf`, déjalo para después.
</details>

### 10.2 Sitio estático (`terraform-azure/01-static-website`)
**Equivale a:** 6.2

**Meta:** publicar una página web desde Azure Storage.
1. Carpeta nueva. Copia tu `versions.tf` y quita `storage_use_azuread` y `resource_providers_to_register`.
2. Recursos que necesitas:
   - `azurerm_resource_group` `rg-devops-lab-site`.
   - `random_string` de 8 caracteres, sin mayúsculas ni símbolos, para el nombre.
   - `azurerm_storage_account` (`Standard`, `LRS`).
   - `azurerm_storage_account_static_website` con `index.html`.
   - `azurerm_storage_blob` para `index.html` dentro del contenedor `$web`, con `content_type = "text/html"` y `source_content = templatefile(...)`.
   - Output `website_url` (atributo `primary_web_endpoint`).
3. `terraform apply` y abre la URL. A diferencia de S3, ya viene con **HTTPS**.
4. Cambia `message` y corre `plan`. ¿Actualiza el blob o lo reemplaza?
5. Etiquetas: agrega `tags` a cada recurso. Azure no tiene `default_tags`, así que usa un `locals`.
6. **Limpieza:** `terraform destroy`.

**Preguntas:** En AWS tuviste que abrir el *public access block* y escribir una bucket policy. ¿Por qué aquí el sitio es público aunque `allow_nested_items_to_be_public = false`? ¿Por qué el blob necesita `depends_on`?

<details><summary>Pista: el ID de $web</summary>

`storage_container_id = "${azurerm_storage_account.site.id}/blobServices/default/containers/$web"`
</details>

<details><summary>Solución</summary>

`exercises/solutions/terraform-azure/01-static-website/`
</details>

### 10.3 Mínimo privilegio con Entra ID y RBAC (`terraform-azure/02-identity`)
**Equivale a:** 6.3

**Meta:** una identidad para Jenkins que solo puede escribir en un contenedor.
1. Crea un resource group, una storage account de reportes con `shared_access_key_enabled = false` y un contenedor privado `reports`. En el provider pon `storage_use_azuread = true`.
2. Agrega el provider `hashicorp/azuread` `~> 3.10` y crea `azuread_application` (`jenkins-deployer`), `azuread_service_principal` y `azuread_application_password` con caducidad de 90 días.
3. Une las piezas con `azurerm_role_assignment`: rol **Storage Blob Data Contributor**, alcance = **el contenedor**, identidad = el service principal.
4. Outputs: `tenant_id`, `reports_storage_account`, `jenkins_client_id` y `jenkins_client_secret` con `sensitive = true`.
5. Aplica y demuestra el mínimo privilegio. `AZURE_CONFIG_DIR` abre una sesión aparte, así no pierdes la tuya:
   ```bash
   # Guarda los valores ANTES de cambiar de identidad
   ACC=$(terraform output -raw reports_storage_account)
   ID=$(terraform output -raw jenkins_client_id)
   PASS=$(terraform output -raw jenkins_client_secret)
   TENANT=$(terraform output -raw tenant_id)

   export AZURE_CONFIG_DIR=$(mktemp -d)
   az login --service-principal --username "$ID" --password="$PASS" --tenant "$TENANT" --allow-no-subscriptions
   echo test > r.txt
   az storage blob upload --auth-mode login --account-name $ACC -c reports -n r.txt -f r.txt --overwrite   # funciona
   az storage container list --auth-mode login --account-name $ACC    # falla: no tiene permiso sobre la cuenta
   az group create -n prueba -l eastus2                                # falla: no puede crear nada

   rm -rf "$AZURE_CONFIG_DIR" r.txt; unset AZURE_CONFIG_DIR PASS       # vuelves a ser tú
   az account show --query user.name
   ```
   Los permisos nuevos pueden tardar varios minutos en llegar. Si la subida falla con `AuthorizationPermissionMismatch`, espera y repite.
6. **Conserva este stack** hasta terminar 11.5. Guarda solo unos KB.

**Preguntas:** ¿Qué es el alcance (*scope*) y qué cambiaría si fuera la suscripción? ¿Diferencia entre app registration y service principal? El rol también permite leer y **borrar** reportes: ¿qué `data_actions` tendría un rol propio que solo escribe?

<details><summary>Pista: rol propio que solo escribe (extra)</summary>

`azurerm_role_definition` con un bloque `permissions` y
`data_actions = ["Microsoft.Storage/storageAccounts/blobServices/containers/blobs/write", "Microsoft.Storage/storageAccounts/blobServices/containers/blobs/add/action"]`.
Después asigna `role_definition_id` en lugar de `role_definition_name`.
</details>

<details><summary>Solución</summary>

`exercises/solutions/terraform-azure/02-identity/`. Ignora `infra-sp.tf` hasta 11.5.
</details>

### 10.4 Estado remoto con bloqueo
**Equivale a:** 6.4

**Meta:** sacar el estado de tu laptop para que Jenkins (11.5) pueda usarlo.
1. En `00-bootstrap` agrega un resource group, una storage account `tfstate<sufijo>` sin llaves (`shared_access_key_enabled = false`) y con **versionado**, un contenedor privado `tfstate` y una `azurerm_storage_management_policy` que borre versiones viejas.
2. Date a ti mismo el rol **Storage Blob Data Contributor** sobre esa cuenta (`data "azurerm_client_config"` tiene tu `object_id`). Agrega el output con el nombre y aplica.
3. En `02-identity` crea `backend.tf` con un backend `azurerm`: tu cuenta, `container_name = "tfstate"`, `key = "02-identity.tfstate"` y `use_azuread_auth = true`.
4. Corre `terraform init -migrate-state`, responde `yes`, borra los `terraform.tfstate*` locales y comprueba que `terraform plan` diga **No changes**. Si da error 403, espera unos minutos: es el rol del paso 2.
5. Para ver el bloqueo, corre `terraform apply` en una terminal y déjalo esperando tu `yes`. En otra corre `terraform plan`: falla con *state lock*.

**Preguntas:** Eres *Owner* de la suscripción. ¿Por qué necesitas otro rol para leer un blob? ¿Cómo bloquea Azure el estado sin un archivo `.tflock`? ¿Por qué `00-bootstrap` conserva su estado local?

<details><summary>Solución</summary>

Parte "10.4" de `exercises/solutions/terraform-azure/00-bootstrap/main.tf`, y `02-identity/backend.tf.example`.
</details>

### 🧹 Limpieza al terminar el día
1. `terraform destroy` en cada stack que usaste, menos `00-bootstrap` (y `02-identity` si sigues con 11).
2. Corre `scripts/azure-cleanup-check.sh`. **Solo muestra; no borra nada.** Es normal que aparezca un grupo `NetworkWatcherRG`: lo crea Azure solo y vacío no cobra.
3. Salida de emergencia si un `destroy` se atora: `az group delete -n <grupo>` borra el grupo con todo lo que tiene dentro. No hay forma de deshacerlo.

Sigue con [11 · Azure con Terraform, parte 2](11-azure-vm.md).
