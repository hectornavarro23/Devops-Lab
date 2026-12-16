#!/usr/bin/env bash
# Builds the practice material used in exercises/01-linux.md
set -euo pipefail

# 1. A web access log with ~5000 lines to analyse with grep/awk/sort/uniq
mkdir -p /var/log/webapp
python3 - <<'PY'
import random, datetime
random.seed(42)
ips = [f"10.0.{random.randint(0,5)}.{random.randint(1,254)}" for _ in range(40)] + ["203.0.113.66"]
paths = ["/", "/login", "/api/items", "/api/items/7", "/health", "/admin", "/static/app.js"]
codes = [200]*20 + [201, 301, 304, 404, 404, 500]
start = datetime.datetime(2026, 12, 1, 0, 0, 0)
with open("/var/log/webapp/access.log", "w") as f:
    for i in range(5000):
        t = start + datetime.timedelta(seconds=i*17)
        ip = random.choice(ips)
        path = random.choice(paths)
        code = random.choice(codes)
        if ip == "203.0.113.66":          # the "attacker" hammering /admin
            path, code = "/admin", 401
        f.write(f'{ip} - - [{t:%d/%b/%Y:%H:%M:%S} +0000] "GET {path} HTTP/1.1" {code} {random.randint(200,5000)}\n')
    for i in range(300):
        t = start + datetime.timedelta(hours=3, seconds=i)
        f.write(f'203.0.113.66 - - [{t:%d/%b/%Y:%H:%M:%S} +0000] "POST /login HTTP/1.1" 401 112\n')
PY

# 2. A script with wrong permissions and a bug (Windows line endings)
mkdir -p /opt/tools
printf '#!/bin/bash\r\necho "Backup started at $(date)"\r\n' > /opt/tools/backup.sh
chmod 600 /opt/tools/backup.sh

# 3. A big hidden file eating disk space
mkdir -p /srv/data/.cache/tmp
head -c 50M /dev/zero > /srv/data/.cache/tmp/.old-dump.bin

# 4. A config file to edit with sed
mkdir -p /etc/webapp
cat > /etc/webapp/app.conf <<CONF
# webapp configuration
port=8080
debug=true
log_level=DEBUG
db_host=localhost
CONF

# 5. A shared folder for the "team" exercise
groupadd -f developers
mkdir -p /srv/shared
