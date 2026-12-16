# 01 · Linux fundamentals (6–10 h)

Connect with `ssh -p 2222 student@localhost` (password `student`). Everything below happens on the lab box. Try each task before opening the hint, and only open the solution after a real attempt.

---

### 1.1 Find your way around
**Goal:** Learn where things live in a Linux filesystem.
1. Print your current directory, your user, your groups and the OS version.
2. List everything in `/etc/webapp`, including hidden files, with sizes in human units.
3. Explain in one line each what lives in `/etc`, `/var/log`, `/opt`, `/srv`, `/home`, `/tmp`.

<details><summary>Hint</summary>`pwd`, `whoami`, `id`, `cat /etc/os-release`, `ls -lah`. Look up <code>man hier</code>.</details>
<details><summary>Solution</summary>

```bash
pwd; whoami; id; cat /etc/os-release
ls -lah /etc/webapp
```
`/etc` system config · `/var/log` logs · `/opt` add-on software · `/srv` data served by this machine · `/home` users' files · `/tmp` temporary, cleared on reboot.
</details>

---

### 1.2 Log analysis (very common in interviews)
**Goal:** Answer questions from a ~5,300-line web log at `/var/log/webapp/access.log` using only the command line.
1. How many requests are there in total?
2. What are the top 5 IP addresses by number of requests?
3. How many responses were HTTP 500?
4. One IP looks like an attacker. Which one, and what is it doing?
5. Save a report of "status code → count" to `~/status-report.txt`.

<details><summary>Hint</summary>`wc -l`, `awk '{print $1}'`, `sort | uniq -c | sort -rn | head`, `grep`. The status code is field 9.</details>
<details><summary>Solution</summary>

```bash
wc -l /var/log/webapp/access.log
awk '{print $1}' /var/log/webapp/access.log | sort | uniq -c | sort -rn | head -5
awk '$9 == 500' /var/log/webapp/access.log | wc -l
grep 203.0.113.66 /var/log/webapp/access.log | awk '{print $6, $7, $9}' | sort | uniq -c
awk '{print $9}' /var/log/webapp/access.log | sort | uniq -c | sort -rn > ~/status-report.txt
```
`203.0.113.66` is brute-forcing: hundreds of `POST /login` → 401 in a few minutes, plus repeated `/admin` → 401.
</details>

---

### 1.3 Permissions and a broken script
**Goal:** Make `/opt/tools/backup.sh` run.
1. Try running it: `/opt/tools/backup.sh`. Why does it fail?
2. Fix the permissions so every user can run it, but only root can edit it.
3. It still fails with a strange error. Find out why and fix it.

<details><summary>Hint</summary>`ls -l`, `chmod`, `sudo`. For the second problem, try `cat -A` on the file and look at the line endings.</details>
<details><summary>Solution</summary>

```bash
ls -l /opt/tools/backup.sh          # -rw------- root: nobody else can read or run it
sudo chmod 755 /opt/tools/backup.sh # rwxr-xr-x
/opt/tools/backup.sh                # "bad interpreter: /bin/bash^M"
cat -A /opt/tools/backup.sh         # shows ^M$ = Windows CRLF line endings
sudo sed -i 's/\r$//' /opt/tools/backup.sh
/opt/tools/backup.sh
```
Remember the numbers: r=4, w=2, x=1, for owner/group/others.
</details>

---

### 1.4 The disk is full!
**Goal:** Find what is using space under `/srv`.
1. Show free disk space for all filesystems.
2. Find the biggest directories under `/srv`, including hidden ones.
3. Find every file over 10 MB anywhere under `/srv` and delete the junk one.

<details><summary>Hint</summary>`df -h`, `du -ah /srv | sort -rh | head`, `find /srv -type f -size +10M`.</details>
<details><summary>Solution</summary>

```bash
df -h
sudo du -ah /srv | sort -rh | head
sudo find /srv -type f -size +10M -exec ls -lh {} \;
sudo rm /srv/data/.cache/tmp/.old-dump.bin
```
</details>

---

### 1.5 Users, groups and a shared folder
**Goal:** Set up a folder where a team can collaborate.
1. Create users `ana` and `luis`, both in the `developers` group.
2. Make `/srv/shared` owned by group `developers`, writable by the group, with no access for others.
3. Make new files in it inherit the group automatically.
4. Prove it: become `ana`, create a file, then check that `luis` can edit it.

<details><summary>Hint</summary>`useradd -m -G`, `chgrp`, `chmod 2770` (the 2 is the setgid bit), `sudo -u ana`.</details>
<details><summary>Solution</summary>

```bash
sudo useradd -m -G developers ana
sudo useradd -m -G developers luis
sudo chgrp developers /srv/shared
sudo chmod 2770 /srv/shared
sudo -u ana bash -c 'umask 002; echo hello > /srv/shared/notes.txt'
ls -l /srv/shared
sudo -u luis bash -c 'echo edit >> /srv/shared/notes.txt' && echo "luis can edit"
```
</details>

---

### 1.6 Edit config with `sed`, write a Bash script
**Goal:** Automate a change the way you would in a pipeline.
1. Without opening an editor, set `debug=false` and `log_level=INFO` in `/etc/webapp/app.conf` (keep a backup).
2. Write `~/healthcheck.sh` that:
   - takes a URL as an argument (default `http://localhost:8000/health`),
   - prints `OK` and exits 0 if it answers HTTP 200, otherwise prints `FAIL` and exits 1,
   - logs each run with a timestamp to `~/healthcheck.log`.
3. Run it every minute with `cron`. (Start cron with `sudo service cron start`.)

<details><summary>Hint</summary>`sed -i.bak`, `curl -s -o /dev/null -w '%{http_code}'`, `$1`, `${1:-default}`, `crontab -e`.</details>
<details><summary>Solution</summary>

```bash
sudo sed -i.bak -e 's/^debug=.*/debug=false/' -e 's/^log_level=.*/log_level=INFO/' /etc/webapp/app.conf
```
```bash
#!/usr/bin/env bash
set -uo pipefail
URL="${1:-http://localhost:8000/health}"
CODE=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$URL")
if [ "$CODE" = "200" ]; then RESULT=OK; RC=0; else RESULT=FAIL; RC=1; fi
echo "$(date -Is) $URL $CODE $RESULT" >> ~/healthcheck.log
echo "$RESULT"
exit $RC
```
```bash
chmod +x ~/healthcheck.sh
sudo service cron start
( crontab -l 2>/dev/null; echo "* * * * * $HOME/healthcheck.sh https://example.com" ) | crontab -
sleep 70; cat ~/healthcheck.log
```
</details>

---

### 1.7 Processes, networking and SSH keys
**Goal:** Practise the commands you will use when debugging servers.
1. Start `sleep 1000 &`, find its PID two different ways, then kill it.
2. Show which ports are listening on the box and which process owns each.
3. From the box, resolve `github.com` and check you can reach it on port 443.
4. On **your laptop**, create an SSH key and set up key-based login to the box, so `ssh -p 2222 student@localhost` no longer asks for a password.

<details><summary>Hint</summary>`ps aux | grep`, `pgrep`, `kill`, `ss -tulpn`, `dig`, `curl -I`, `ssh-keygen`, `ssh-copy-id -p 2222`.</details>
<details><summary>Solution</summary>

```bash
sleep 1000 &
pgrep sleep; ps aux | grep '[s]leep'
kill %1            # or: kill <PID>
sudo ss -tulpn
dig +short github.com; curl -sI https://github.com | head -1
# on your laptop:
ssh-keygen -t ed25519 -C "lab"
ssh-copy-id -p 2222 student@localhost
```
</details>

---

## ✅ Done when
- You can solve 1.2 and 1.4 without hints. These are classic interview tasks.
- Your `healthcheck.sh` is committed to your GitHub repo (see exercise 02).

**Practise more:** [OverTheWire Bandit](https://overthewire.org/wargames/bandit/) is a free game that teaches the Linux command line.
