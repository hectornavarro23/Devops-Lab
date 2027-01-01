# 12 · Helm: empaqueta y despliega tu app en Kubernetes (3–4 h)

> **Cómo funciona este módulo:** conviertes los YAML de `k8s/` en un **chart** de Helm y lo despliegas en dos ambientes, dev y prod. Tu código va en `helm/inventory-api/` y la solución está en `exercises/solutions/helm/inventory-api/`. Intenta 15–20 minutos antes de mirar.
>
> **Antes:** haz [08 · Kubernetes](08-kubernetes.md). Aquí se da por hecho que ya sabes qué es un pod, un Deployment, un Service y un ConfigMap.
>
> **Costo: cero.** Todo corre en tu máquina con kind. No toca Azure ni AWS.

## Lo que ya sabes, con otro nombre
| Terraform (10–11) | Helm | Diferencia que preguntan en entrevistas |
|---|---|---|
| Stack | **Chart** | El chart es un paquete reutilizable; se instala muchas veces |
| `variables.tf` + `terraform.tfvars` | `values.yaml` + `values-prod.yaml` | El último `-f` gana, y `--set` gana sobre todos |
| `templatefile()` | Plantillas `{{ .Values.x }}` | Helm genera YAML y se lo manda a Kubernetes |
| `terraform plan` | `helm template` / `--dry-run=server` | Helm muestra el YAML final, **no** la diferencia con lo que hay |
| `terraform apply` | `helm upgrade --install` | |
| Estado (`tfstate`) | **Release**, guardado en Secrets del clúster | Helm guarda **historial** y por eso puede hacer rollback |
| `terraform destroy` | `helm uninstall` | |

### 12.0 Herramientas y clúster
1. Instala Helm 4 en WSL Ubuntu ([guía oficial](https://helm.sh/docs/install/)):
   ```bash
   curl -fsSL -o /tmp/get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-4
   chmod 700 /tmp/get_helm.sh && /tmp/get_helm.sh
   helm version      # debe decir v4.x
   ```
   ⚠️ Muchos tutoriales son de **Helm 3**, que deja de recibir parches de seguridad el [10 de febrero de 2027](https://helm.sh/blog/helm-v3-end-of-life). Los charts con `apiVersion: v2` sirven en los dos, pero cambian algunas opciones: `--atomic` ahora es `--rollback-on-failure`.
2. Crea el clúster y carga **dos** versiones de la imagen. Desde la raíz del repo:
   ```bash
   kind get clusters                 # si ya aparece "lab", salta la línea siguiente
   kind create cluster --name lab
   kubectl config use-context kind-lab

   for v in 1.0 1.1; do
     docker build -t inventory-api:$v --build-arg APP_VERSION=$v app/
     kind load docker-image inventory-api:$v --name lab
   done
   ```
3. Si quedó algo del módulo 08 en el clúster, bórralo: `kubectl delete -f k8s/ --ignore-not-found`.

### 12.1 Tu primer chart
**Meta:** instalar con Helm lo mismo que hacías con `kubectl apply -f k8s/`.
1. Crea esta estructura. No uses `helm create`: genera una docena de archivos que todavía no necesitas.
   ```
   helm/inventory-api/
   ├── Chart.yaml          # nombre y versiones
   ├── values.yaml         # valores por defecto
   └── templates/
       ├── deployment.yaml # copia de k8s/deployment.yaml
       └── service.yaml    # copia de k8s/service.yaml
   ```
2. En `Chart.yaml`: `apiVersion: v2`, `name: inventory-api`, `version: 0.1.0` y `appVersion: "1.0"`.
3. En `values.yaml` define `replicaCount: 2`, `image.repository`, `image.tag: ""`, `image.pullPolicy`, `service.port` y `resources`.
4. En las plantillas cambia los valores fijos por `{{ .Values... }}`. Si `image.tag` está vacío, usa `.Chart.AppVersion`.
5. Cambia el nombre de los recursos por `{{ .Release.Name }}`.
6. Revisa **antes** de instalar:
   ```bash
   cd helm/inventory-api
   helm lint .
   helm template inventory-api .                        # el YAML final, sin tocar el clúster
   helm template inventory-api . --set replicaCount=5 | grep replicas
   ```
7. Instala y prueba:
   ```bash
   helm install inventory-api . --wait --timeout 60s
   helm list
   kubectl get deploy,pods,svc
   kubectl port-forward svc/inventory-api 8003:80       # déjalo abierto
   curl localhost:8003/health                           # en otra terminal
   ```
   `port-forward` se conecta a **un** pod. Cada vez que una actualización reemplace los pods, córtalo con Ctrl+C y ábrelo de nuevo.
8. Quítalo: `helm uninstall inventory-api`.

**Preguntas:** ¿Diferencia entre `version` y `appVersion`? ¿Qué pasa si escribes `tag: 1.10` sin comillas? Compruébalo con `helm template`. ¿Para qué sirve `--wait`?

<details><summary>Pista: tag con valor por defecto</summary>

`image: "{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}"`
</details>

<details><summary>Pista: pasar el bloque resources completo</summary>

```yaml
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
```
`nindent 12` agrega un salto de línea y 12 espacios. Si el número no coincide, el YAML queda mal. El `-` de `{{-` borra el espacio anterior.
</details>

<details><summary>Pista: "exists and cannot be imported into the current release"</summary>

Ese recurso ya existe y lo creaste con `kubectl`, no con Helm. Helm no toma recursos ajenos. Corre el paso 3 de 12.0.
</details>

<details><summary>Respuesta: tag sin comillas</summary>

YAML lee `1.10` como número y se convierte en `1.1`: desplegarías **otra versión** sin ningún error. Los tags van siempre entre comillas.
</details>

### 12.2 Un chart, dos ambientes
**Meta:** desplegar dev y prod con las mismas plantillas.
1. Agrega `environment: local` a `values.yaml`.
2. Crea `templates/configmap.yaml` con `APP_VERSION` igual a `<tag>-<environment>` y cárgalo en el Deployment con `envFrom`.
3. Crea dos archivos que tengan **solo lo que cambia**:
   - `values-dev.yaml`: 1 réplica, `environment: dev`.
   - `values-prod.yaml`: 3 réplicas, `environment: prod`, y `requests.cpu` de `100m`.
4. Instala cada uno en su namespace. `upgrade --install` instala si no existe y actualiza si ya existe, por eso es el comando que se usa en pipelines:
   ```bash
   helm upgrade --install inventory-api . -n dev  --create-namespace -f values-dev.yaml  --wait --timeout 60s
   helm upgrade --install inventory-api . -n prod --create-namespace -f values-prod.yaml --wait --timeout 60s

   helm list -A
   kubectl get pods -A | grep inventory-api      # 1 en dev, 3 en prod
   kubectl port-forward -n prod svc/inventory-api 8003:80
   curl localhost:8003/health                    # {"status":"ok","version":"1.0-prod"}
   ```
5. Mueve lo repetido (etiquetas y tag) a `templates/_helpers.tpl` con `define`, y úsalo con `include`. Si cambias las etiquetas del `selector`, el siguiente `upgrade` falla con *field is immutable*: Kubernetes no deja cambiarlas en un Deployment que ya existe. En el lab, desinstala dev y prod y repite el paso 4.

**Preguntas:** En `values-prod.yaml` solo pusiste `requests.cpu`. ¿Qué pasó con `requests.memory` y con `limits`? ¿Por qué las dos instalaciones pueden llamarse igual?

<details><summary>Solución</summary>

`exercises/solutions/helm/inventory-api/`
</details>

### 12.3 Actualizar, fallar y regresar
**Meta:** que un despliegue malo se deshaga solo.
1. Sube prod a la 1.1:
   ```bash
   helm upgrade inventory-api . -n prod -f values-prod.yaml --set image.tag=1.1 --wait --timeout 90s
   helm history inventory-api -n prod
   ```
2. Ahora despliega una versión que no existe:
   ```bash
   helm upgrade inventory-api . -n prod -f values-prod.yaml --set image.tag=9.9 \
     --rollback-on-failure --timeout 30s
   ```
   Mientras esperas, corre `kubectl get pods -n prod` en otra terminal. ¿Los pods viejos siguen funcionando?
3. Mira `helm history` otra vez: la revisión fallida quedó registrada y Helm creó una nueva que regresa a la anterior.
4. Haz un rollback a mano y comprueba `/health`:
   ```bash
   helm rollback inventory-api 1 -n prod --wait
   ```
5. **El error más común:** actualiza prod y *olvida* el `-f`:
   ```bash
   helm upgrade inventory-api . -n prod --set image.tag=1.1 --wait
   kubectl get deploy -n prod
   helm get values inventory-api -n prod
   ```
   ¿Cuántas réplicas tiene prod ahora? ¿Qué dice `environment`? Arréglalo repitiendo el comando del paso 1.

**Preguntas:** ¿Un rollback borra revisiones o agrega una? Con la imagen 1.1, `helm list` sigue diciendo `APP VERSION 1.0`: ¿por qué? ¿Qué **no** deshace un rollback? Piensa en una migración de base de datos.

<details><summary>Respuesta: paso 5</summary>

2 réplicas y ambiente `local`. En cuanto pasas algún valor (`--set` o `-f`), Helm parte de los valores por defecto del chart, no de los de la revisión anterior. Por eso en un pipeline se pasan siempre **todos** los archivos `-f`.
</details>

### 12.4 Dos problemas reales
**A. Cambias la configuración y la app no se entera.**
1. Corre `helm upgrade` en dev con `--set environment=qa`.
2. Compara `kubectl get cm inventory-api -n dev -o yaml` con lo que responde `/health`. ¿Coinciden? Si copiaste la solución ya está arreglado: quita la anotación `checksum/config`, corre un `upgrade` normal y repite.
3. Un pod lee sus variables de entorno solo al arrancar, y cambiar un ConfigMap no lo reinicia. Haz que el cambio de configuración también cambie el pod.

<details><summary>Pista</summary>

En `spec.template.metadata` del Deployment:
```yaml
      annotations:
        checksum/config: {{ include (print $.Template.BasePath "/configmap.yaml") . | sha256sum }}
```
</details>

**B. Alguien cambió algo a mano.**
1. Simula a un compañero apurado y luego despliega normal:
   ```bash
   kubectl scale deploy/inventory-api -n dev --replicas=4
   helm upgrade inventory-api . -n dev -f values-dev.yaml --wait --timeout 60s
   ```
2. Helm 4 se detiene: `conflict with "kubectl" ... .spec.replicas`. Kubernetes recuerda quién es dueño de cada campo, y ahora `replicas` es de `kubectl`.
3. Decide quién tiene la razón. Si es el chart:
   ```bash
   helm upgrade inventory-api . -n dev -f values-dev.yaml --force-conflicts --wait --timeout 60s
   ```

**Preguntas:** ¿Qué hacía Terraform con un cambio hecho a mano en el portal (11.2)? ¿Por qué no conviene poner `--force-conflicts` siempre en el pipeline?

### 12.5 Prueba y empaqueta
1. Crea `templates/tests/test-health.yaml`: un pod con la anotación `"helm.sh/hook": test` que llame a `/health` por el Service. Tu imagen ya trae Python, así que no necesitas otra.
2. Córrelo:
   ```bash
   helm test inventory-api -n dev      # Phase: Succeeded
   ```
3. Sube `version` a `0.2.0` en `Chart.yaml` y crea el paquete:
   ```bash
   helm package . -d /tmp
   helm show values /tmp/inventory-api-0.2.0.tgz
   helm install demo /tmp/inventory-api-0.2.0.tgz -n demo --create-namespace --wait --timeout 60s
   helm uninstall demo -n demo
   ```

Ese `.tgz` es lo que un equipo publica en un registro. ACR (11.6) y ECR guardan charts igual que imágenes, con `helm push`.

**Así se ve en un pipeline** (para leer; el Jenkins del lab no tiene Helm ni acceso a tu clúster de kind):
```groovy
stage('Deploy prod') {
    steps {
        sh '''
            helm upgrade --install inventory-api helm/inventory-api \
              -n prod --create-namespace -f helm/inventory-api/values-prod.yaml \
              --set image.tag=$TAG --rollback-on-failure --timeout 2m
            helm test inventory-api -n prod
        '''
    }
}
```
**Pregunta:** ¿Qué partes de tu `Jenkinsfile` (05) reemplaza `--rollback-on-failure`?

### 🧹 Limpieza
```bash
helm uninstall inventory-api -n dev
helm uninstall inventory-api -n prod
kind delete cluster --name lab
```

## ✅ Listo cuando
Puedes explicar chart, release y values; desplegar la misma app en dos ambientes; provocar un despliegue fallido y ver cómo se deshace solo.

**Para entrevista:** "Empaqueté mi API en un chart de Helm con un archivo de valores por ambiente. Despliego con `helm upgrade --install` y `--rollback-on-failure`, así que si los pods no quedan listos, vuelve solo a la versión anterior."
