# 03 · Docker (5–6 h)

> **Why this is in the lab:** Docker is in most DevOps job ads, and it is how Jenkins builds and ships the app in this lab. Containers are also the step before Kubernetes.

Run these on **your laptop** (your own Docker), from the `devops-lab` folder.

### 3.1 Run, inspect, clean up
1. Run `nginx` detached on port 8081 and open http://localhost:8081.
2. Show running containers, the nginx logs, and open a shell inside it.
3. Stop and remove it. Then list and remove unused images.

<details><summary>Solution</summary>

```bash
docker run -d --name web -p 8081:80 nginx
docker ps; docker logs web; docker exec -it web sh
docker stop web && docker rm web
docker images; docker image prune
```
</details>

### 3.2 Build the sample app image
1. Read `app/Dockerfile` and explain each line to yourself (or out loud, as in an interview).
2. Build it as `inventory-api:1.0` and run it on port 8001.
3. Call `http://localhost:8001/health` and `/api/items`.
4. Check the image size with `docker images`. Why is `python:3.12-slim` used and not `python:3.12`?

<details><summary>Solution</summary>

```bash
docker build -t inventory-api:1.0 --build-arg APP_VERSION=1.0 app/
docker run -d --name api -p 8001:8000 inventory-api:1.0
curl localhost:8001/health; curl localhost:8001/api/items
docker rm -f api
```
`slim` images are several hundred MB smaller. That means faster pulls, faster deploys, and fewer packages with security holes.
</details>

### 3.3 Volumes, networks and environment variables
1. Create a network `labnet`. Run `postgres:16` on it with a named volume `pgdata` and `POSTGRES_PASSWORD=secret`.
2. From a second container on the same network, connect with `psql -h <container-name>`.
3. Remove the postgres container, start a new one with the same volume, and prove your data survived.

<details><summary>Solution</summary>

```bash
docker network create labnet
docker run -d --name db --network labnet -e POSTGRES_PASSWORD=secret -v pgdata:/var/lib/postgresql/data postgres:16
docker run -it --rm --network labnet postgres:16 psql -h db -U postgres -c "CREATE TABLE t(x int); INSERT INTO t VALUES (1);"
docker rm -f db
docker run -d --name db --network labnet -e POSTGRES_PASSWORD=secret -v pgdata:/var/lib/postgresql/data postgres:16
sleep 5; docker run -it --rm --network labnet postgres:16 psql -h db -U postgres -c "SELECT * FROM t;"
docker rm -f db; docker volume rm pgdata; docker network rm labnet
```
</details>

### 3.4 Read the lab's `docker-compose.yml`
Answer: Which service is privileged and why? What would happen to Jenkins jobs after `docker compose down -v`? Why does Jenkins use `DOCKER_HOST=tcp://docker:2376` and not the host's socket?

### 3.5 Stretch: push to a registry
Create a free Docker Hub account, tag the image as `<your-user>/inventory-api:1.0` and `docker push` it. Later (exercise 06) you will push to AWS ECR instead.

## ✅ Done when
You can write a Dockerfile for a small app from memory and explain image vs container, layer caching, volumes and port mapping.
