# 08 · Kubernetes basics, locally and for free (5–6 h)

> **Why this is in the lab:** many DevOps roles mention Kubernetes. A managed cluster on AWS (EKS) costs about US$0.10/hour for the control plane alone, so this lab uses **kind** (Kubernetes in Docker) on your laptop at zero cost. The skills transfer directly.

Install [kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation) and [kubectl](https://kubernetes.io/docs/tasks/tools/).

### 8.1 Create a cluster and load your image
```bash
kind create cluster --name lab
kubectl get nodes
docker build -t inventory-api:1.0 --build-arg APP_VERSION=1.0 app/
kind load docker-image inventory-api:1.0 --name lab
```

### 8.2 Deploy
```bash
kubectl apply -f k8s/
kubectl get deploy,pods,svc
kubectl port-forward svc/inventory-api 8002:80
curl localhost:8002/health
```
Read `k8s/deployment.yaml`. What do `replicas`, `readinessProbe`, `livenessProbe` and `resources` do?

### 8.3 Self-healing and scaling
1. Delete a pod: `kubectl delete pod <name>`. What happens? Why?
2. Scale to 5 replicas with `kubectl scale`, then back to 2 by editing the YAML and re-applying. Which method is better for a team, and why?
3. Break the readiness probe path (e.g. `/healthz`), apply, and watch `kubectl get pods -w`. Fix it.

### 8.4 Rolling update and rollback
1. Change something in the app, build `inventory-api:1.1`, `kind load` it, and `kubectl set image deploy/inventory-api api=inventory-api:1.1`.
2. Watch `kubectl rollout status deploy/inventory-api`.
3. Roll back with `kubectl rollout undo deploy/inventory-api`.

### 8.5 ConfigMaps and debugging
1. Put `APP_VERSION` in a ConfigMap and load it with `envFrom`. Verify `/health` shows it.
2. Practise: `kubectl describe pod`, `kubectl logs`, `kubectl exec -it <pod> -- sh`, `kubectl get events --sort-by=.lastTimestamp`.

### Cleanup
`kind delete cluster --name lab`

## ✅ Done when
You can explain Pod, Deployment, Service, ConfigMap, probes and rolling updates, and you can debug a pod that will not start.
