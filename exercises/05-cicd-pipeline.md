# 05 · CI/CD pipeline with Jenkins (6–8 h)

**Goal:** A real pipeline: every push to GitHub → lint → test → build a Docker image → deploy → smoke test.

Requires: exercise 02 done (your lab is on GitHub).

### 5.1 Create the pipeline job from your repo
1. New Item → **Pipeline** → name `inventory-api`.
2. Pipeline → Definition: **Pipeline script from SCM** → Git → your repo URL → branch `*/main` → Script Path `Jenkinsfile`.
   (Public repo: no credentials needed. Private repo: add a GitHub personal access token as a "Username with password" credential.)
3. Build Now. The starter `Jenkinsfile` runs Checkout → Test → Build image.
4. Open the build → **Tests** to see the JUnit results.

<details><summary>If "Test" fails with a Docker error</summary>Check `docker compose ps`: `lab-dind` must be running. In the job console, `docker version` must show both Client and Server.</details>

### 5.2 Break it on purpose
1. Change a test so it fails, push, build. Watch the pipeline stop at **Test**, and note that no image is built.
2. Add a line longer than 100 characters to `app.py`. Watch `flake8` fail.
3. Fix both and push. This is the core value of CI: broken code never gets shipped.

### 5.3 Trigger on every push
GitHub webhooks cannot reach `localhost`, so use polling:
add `triggers { pollSCM('H/2 * * * *') }` to the Jenkinsfile, push, run once manually, then push a small change and wait up to 2 minutes.

*Stretch:* expose Jenkins with a tunnel (e.g. ngrok) and set up a real GitHub webhook (`/github-webhook/`) instead.

### 5.4 Add Deploy and Smoke test stages
Edit `Jenkinsfile`:
1. **Deploy** stage: stop and remove any old `inventory-api` container, then run the new image as `inventory-api` with `-p 8000:8000`. Only deploy from the `main` branch.
2. **Smoke test** stage: call `http://docker:8000/health` with `curl` (retry for up to 30 s) and fail the build if it does not return `"status": "ok"`.
3. Open http://localhost:8000/health on your laptop. The `version` field should match the Jenkins build number.

<details><summary>Hint</summary>`docker rm -f inventory-api || true`, `docker run -d --name ... --restart unless-stopped`, `for i in $(seq 1 15); do curl -fs ... && exit 0; sleep 2; done; exit 1`. The `docker` hostname is the dind service, which publishes port 8000.</details>
<details><summary>Solution</summary>See <code>exercises/solutions/Jenkinsfile.final</code>.</details>

### 5.5 Rollback
Images are tagged with the build number. Add a parameter `ROLLBACK_TO` (string). When it is set, skip Test/Build and deploy `inventory-api:<ROLLBACK_TO>` instead. Try rolling back to an earlier build.

### 5.6 Stretch goals (pick any)
- **Deploy to the Linux box over SSH:** add the key from exercise 1.7 as an "SSH Username with private key" credential and use `sshagent` to copy `healthcheck.sh` to `student@linux-box` and run it against `http://docker:8000/health`.
- **Multibranch pipeline:** let Jenkins build every branch and PR; deploy only `main`.
- **Coverage gate:** `pytest --cov=app --cov-fail-under=80`.
- **Security scan:** run [Trivy](https://trivy.dev) on the image (`docker run --rm aquasec/trivy image ...`) and fail on CRITICAL.
- **Notifications:** send a message to a Slack or Discord webhook on failure (store the URL as a credential).

## ✅ Done when
A push to `main` ends with the new version live on http://localhost:8000 with no manual steps, and a failing test blocks the deploy. Take a screenshot of the Stage View for your portfolio.
