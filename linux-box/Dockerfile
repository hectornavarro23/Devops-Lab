FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      openssh-server sudo vim nano less curl wget git cron rsync tree htop \
      procps iproute2 iputils-ping net-tools dnsutils lsof jq unzip \
      python3 man-db ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /var/run/sshd

# "student" is your practice user (password: student, has sudo).
RUN useradd -m -s /bin/bash student && echo 'student:student' | chpasswd \
 && usermod -aG sudo student

# Practice material for the Linux exercises (logs, a broken script, a mystery file...).
COPY setup-challenges.sh /tmp/setup-challenges.sh
RUN bash /tmp/setup-challenges.sh && rm /tmp/setup-challenges.sh

EXPOSE 22
CMD ["/usr/sbin/sshd", "-D", "-e"]
