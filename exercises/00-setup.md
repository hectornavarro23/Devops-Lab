# 00 · Setup (30 min)

## Goal
Get the lab running on your computer and understand what each piece does.

## What you need
| Tool | Why | Install |
|---|---|---|
| Docker Desktop (Windows/Mac) or Docker Engine (Linux) | Runs the whole lab | https://docs.docker.com/get-docker/ |
| Git | Version control, Jenkins pulls from it | https://git-scm.com/downloads |
| A GitHub account | Hosts your code and your portfolio | https://github.com |
| VS Code (optional) | Editor | https://code.visualstudio.com |
| ~6 GB free disk, 8 GB RAM recommended | Jenkins + images | |

On Windows, use Docker Desktop with the WSL 2 backend and run the commands below from a WSL (Ubuntu) terminal. That alone is good Linux practice.

## Steps
```bash
cd devops-lab
docker compose up -d --build      # first build takes 5–10 min
docker compose ps                 # all 3 services should be "running"
```

| Service | URL / command | Login |
|---|---|---|
| Jenkins | http://localhost:8080 | admin / admin123 |
| Linux box | `ssh -p 2222 student@localhost` | student / student |
| Deployed app (after exercise 05) | http://localhost:8000/health | |

To change the Jenkins password, create a `.env` file next to `docker-compose.yml` with `JENKINS_ADMIN_PASSWORD=something`.

## Architecture
```
 your laptop
 ├── lab-jenkins  (Jenkins UI :8080) ──TLS──► lab-dind  (private Docker engine, app on :8000)
 └── lab-linux    (Ubuntu + SSH :2222)  ◄── Jenkins can deploy here over SSH (stretch goal)
```
Jenkins never touches your own Docker. It talks to `lab-dind`, a Docker engine running inside a container ("Docker-in-Docker"). This is the setup recommended in the official Jenkins docs.

## Check yourself
- [ ] You can log in to Jenkins and see the system message "DevOps Practice Lab".
- [ ] `ssh -p 2222 student@localhost` works and `whoami` prints `student`.
- [ ] `docker compose logs jenkins | tail` shows no errors.

## Troubleshooting
- **Port already in use:** change the left side of the port mapping, e.g. `"8081:8080"`.
- **Jenkins says "offline" or plugins fail:** `docker compose logs -f jenkins`, then `docker compose restart jenkins`.
- **Start again from zero:** `docker compose down -v && docker compose up -d --build`.
- **SSH "host key changed" warning after a rebuild:** `ssh-keygen -R "[localhost]:2222"`.
