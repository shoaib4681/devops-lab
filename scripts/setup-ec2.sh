#!/bin/bash
# Sets up Docker, Node.js and Jenkins on a fresh Ubuntu 24.04 EC2 instance.
# usage: sudo bash setup-ec2.sh <github repo url>
set -euo pipefail

REPO_URL=${1:?give the github repo url}

echo "== system packages =="
apt-get update -y
apt-get install -y ca-certificates curl git fontconfig openjdk-21-jre docker.io

# small instance, so add some swap for jenkins + docker builds
if [ ! -f /swapfile ]; then
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "== docker =="
systemctl enable --now docker
usermod -aG docker ubuntu

echo "== node.js 22 =="
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt-get install -y nodejs

echo "== jenkins =="
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key -o /usr/share/keyrings/jenkins-keyring.asc
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" > /etc/apt/sources.list.d/jenkins.list
apt-get update -y
apt-get install -y jenkins
systemctl stop jenkins

# jenkins user needs docker to build and run the app container
usermod -aG docker jenkins

# skip the setup wizard, everything is configured below
mkdir -p /etc/systemd/system/jenkins.service.d
cat > /etc/systemd/system/jenkins.service.d/override.conf <<CONF
[Service]
Environment="JAVA_OPTS=-Djava.awt.headless=true -Djenkins.install.runSetupWizard=false"
CONF

# plugins
curl -fsSL -o /tmp/jenkins-plugin-manager.jar \
  https://github.com/jenkinsci/plugin-installation-manager-tool/releases/download/2.17.0/jenkins-plugin-manager-2.17.0.jar
java -jar /tmp/jenkins-plugin-manager.jar \
  --war /usr/share/java/jenkins.war \
  --plugin-download-directory /var/lib/jenkins/plugins \
  --plugins workflow-aggregator git pipeline-stage-view pipeline-graph-view
chown -R jenkins:jenkins /var/lib/jenkins/plugins

# admin password is random and saved for root only
if [ ! -f /root/jenkins-admin-password ]; then
  openssl rand -base64 18 > /root/jenkins-admin-password
  chmod 600 /root/jenkins-admin-password
fi

# init script: admin user, anonymous read access, pipeline job from the repo
mkdir -p /var/lib/jenkins/init.groovy.d
cat > /var/lib/jenkins/init.groovy.d/setup.groovy <<GROOVY
import jenkins.model.*
import hudson.security.*
import hudson.plugins.git.*
import org.jenkinsci.plugins.workflow.job.WorkflowJob
import org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition

def j = Jenkins.get()
def realm = new HudsonPrivateSecurityRealm(false)
if (realm.getUser('admin') == null) {
    realm.createAccount('admin', '$(cat /root/jenkins-admin-password)')
}
j.setSecurityRealm(realm)
def auth = new FullControlOnceLoggedInAuthorizationStrategy()
auth.setAllowAnonymousRead(true)
j.setAuthorizationStrategy(auth)
j.setNumExecutors(2)

if (j.getItem('inventory-api') == null) {
    def scm = new GitSCM(GitSCM.createRepoList('${REPO_URL}', null),
        [new BranchSpec('*/main')], null, null, [])
    def job = j.createProject(WorkflowJob, 'inventory-api')
    job.setDescription('Inventory API pipeline: install, test, build image, deploy on EC2')
    job.setDefinition(new CpsScmFlowDefinition(scm, 'Jenkinsfile'))
    job.save()
    // first run registers the pollSCM trigger from the Jenkinsfile
    job.scheduleBuild2(10)
}
j.save()
GROOVY
chown -R jenkins:jenkins /var/lib/jenkins/init.groovy.d

systemctl daemon-reload
systemctl enable --now jenkins

echo "== versions =="
docker --version
node -v
java -version 2>&1 | head -1
systemctl is-active docker jenkins
