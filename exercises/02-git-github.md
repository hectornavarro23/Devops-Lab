# 02 · Git & GitHub (3–4 h)

> **Why this is in the lab:** every CI/CD pipeline starts with a `git push`. Jenkins, GitHub Actions and every cloud deploy tool read from a Git repository, and every DevOps job ad expects Git.

### 2.1 Put the lab in your own repo
**Goal:** Your lab becomes your portfolio repo.
1. Create an **empty** public repo on GitHub called `devops-lab` (no README).
2. Initialise Git in the lab folder, commit everything and push.
3. Check that `.gitignore` keeps out secrets and Terraform state (`git status` should not list any `.tfstate` or `.env`).

<details><summary>Solution</summary>

```bash
cd devops-lab
git init -b main
git add .
git commit -m "Initial lab setup"
git remote add origin https://github.com/<your-user>/devops-lab.git
git push -u origin main
```
GitHub no longer accepts your password for `git push`. Use a [personal access token](https://github.com/settings/tokens) or an SSH key (`ssh-keygen`, then add the `.pub` key in GitHub → Settings → SSH keys).
</details>

### 2.2 Branches and pull requests
**Goal:** Work the way teams do.
1. Create a branch `feature/version-endpoint`.
2. In `app/app.py` add `GET /version` returning `{"version": VERSION}`, and add a test for it.
3. Run the tests locally (`cd app && pip install -r requirements-dev.txt && pytest`).
4. Commit with a clear message, push the branch and open a pull request. Merge it on GitHub.
5. Pull `main` locally and delete the branch.

<details><summary>Solution</summary>

```bash
git switch -c feature/version-endpoint
# edit app.py and tests/test_app.py
git add app/ && git commit -m "Add /version endpoint"
git push -u origin feature/version-endpoint
# open the PR on GitHub, merge it, then:
git switch main && git pull && git branch -d feature/version-endpoint
```
```python
@app.get("/version")
def version():
    return jsonify(version=VERSION)
```
```python
def test_version(client):
    assert "version" in client.get("/version").get_json()
```
</details>

### 2.3 Fix a merge conflict
**Goal:** Stay calm when Git says CONFLICT.
1. On `main`, change the default version in `app/app.py` from `"dev"` to `"v1"` and commit.
2. On a new branch from the **previous** commit, change the same line to `"local"` and commit.
3. Merge the branch into `main`, resolve the conflict, and commit.

<details><summary>Hint</summary>`git switch -c other HEAD~1`, `git merge other`, edit the file to remove the `<<<<<<<`, `=======`, `>>>>>>>` markers, `git add`, `git commit`.</details>

### 2.4 Useful commands to know cold
`git log --oneline --graph --all` · `git diff` · `git stash` · `git restore <file>` · `git revert <sha>` · `git reset --soft HEAD~1` · `git blame <file>`

## ✅ Done when
Your repo is on GitHub with at least one merged pull request.
