FROM jenkins/jenkins:lts-jdk21

# Docker CLI only: the Docker engine itself runs in the "docker" (dind) service.
# Copying the binary from the official image avoids extra apt repositories.
COPY --from=docker:27-cli /usr/local/bin/docker /usr/local/bin/docker

# Plugins (pipeline, git, docker, credentials, JCasC...)
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Configuration as Code: creates the admin user so you skip the setup wizard.
COPY casc.yaml /usr/share/jenkins/casc.yaml
