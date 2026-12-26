# Inventory API (DevOps Lab)

Small Express API used for the DevOps lab. No database, no frontend. Runs on port 3000.

**Student:** Shoaib Zafar (SP23-BSE-027)

## Endpoints

| Method | Path      | Description |
|--------|-----------|-------------|
| GET    | /health   | returns `{"status":"UP"}` when the app is running |
| POST   | /stock    | body `{"quantity": 50, "sold": 20}` returns remaining stock, 400 for bad input or sold > quantity |
| GET    | /metrics  | default Node.js metrics from prom-client for Prometheus |

## Run locally

```bash
npm install
npm test
npm start
```

## Docker

```bash
docker build -t inventory-api:1.0 .
docker run -d --name inventory-api -p 3000:3000 inventory-api:1.0
curl http://localhost:3000/health
```

## CI/CD

- `.github/workflows/ci.yml` runs on every push to main: install, `npm test`, then builds the image. The build job has `needs: test` so it never runs when tests fail.
- `Jenkinsfile` (declarative) runs on the EC2 instance: Install Dependencies, Test, Build Docker Image, Deploy. Jenkins polls GitHub every minute.
- `scripts/setup-ec2.sh` installs Docker, Node.js and Jenkins on Ubuntu 24.04.

## Monitoring

- `ansible/monitoring.yml` installs Prometheus and node_exporter as systemd services.
- `monitoring/prometheus.yml` scrapes the app (`localhost:3000/metrics`) and node_exporter (`localhost:9100`).
- `monitoring/alert_rules.yml` has the `AppDown` alert (`up{job="inventory-api"} == 0` for 30s).

```bash
cd ansible
ansible-playbook -i inventory.ini monitoring.yml
```
