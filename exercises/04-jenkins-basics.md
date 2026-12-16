# 04 · Jenkins basics (4–5 h)

Open http://localhost:8080 and log in as `admin` / `admin123`.

### 4.1 Freestyle job
**Goal:** Understand jobs, builds, workspaces and console output.
1. New Item → Freestyle project `hello-freestyle`.
2. Build step "Execute shell": print the date, `whoami`, `hostname`, `env | sort`, and `docker version`.
3. Build it. Read the console output. Where is the workspace on disk?

<details><summary>Hint</summary>The workspace is `/var/jenkins_home/workspace/<job>`. See the `WORKSPACE` variable in the `env` output.</details>

### 4.2 Parameters and triggers
1. Add a **choice parameter** `ENVIRONMENT` (dev, staging, prod) and a **boolean** `RUN_TESTS`. Print them in the shell step.
2. Add a trigger "Build periodically" with `H/15 * * * *`. What does the `H` mean?
3. Remove the periodic trigger when you are done, so it does not run forever.

<details><summary>Answer</summary>`H` spreads jobs over time using a hash of the job name, so 100 jobs with `H/15` do not all start at the same second.</details>

### 4.3 Your first Pipeline (inline)
New Item → Pipeline `hello-pipeline`, then paste this script:
```groovy
pipeline {
  agent any
  stages {
    stage('Build')  { steps { echo 'Building...'; sh 'sleep 2' } }
    stage('Test')   { steps { echo 'Testing...';  sh 'exit 0' } }
    stage('Deploy') { steps { echo 'Deploying...' } }
  }
  post { always { echo "Result: ${currentBuild.currentResult}" } }
}
```
1. Run it and look at the Stage View.
2. Change `exit 0` to `exit 1`. Which stages run? What does `post` print?
3. Add `input message: 'Deploy to prod?'` to the Deploy stage and approve it manually.

### 4.4 Credentials
1. Manage Jenkins → Credentials → System → Global → Add a "Secret text" with ID `demo-token`.
2. Use it in a pipeline and confirm Jenkins hides it in the log:
```groovy
withCredentials([string(credentialsId: 'demo-token', variable: 'TOKEN')]) {
  sh 'echo "token is $TOKEN"'   // shows ****
}
```
Never hard-code secrets in a Jenkinsfile. This is a common interview question.

### 4.5 Configuration as Code
Open `jenkins/casc.yaml`. Change the `systemMessage`, rebuild with `docker compose up -d --build jenkins` and check the home page. This is how real teams manage Jenkins: in Git, not by clicking.

## ✅ Done when
You can explain: job vs build, freestyle vs pipeline, declarative vs scripted, agent/executor, workspace, credentials, and why JCasC matters.
