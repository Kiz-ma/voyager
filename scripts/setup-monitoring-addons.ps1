Write-Host "Adding Promtail, Loki, and Prometheus Postgres Exporter to monitoring namespace..."

helm repo add grafana https://grafana.github.io/helm-charts
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Loki
helm upgrade --install loki grafana/loki -n monitoring --create-namespace

# Install Promtail
helm upgrade --install promtail grafana/promtail -n monitoring --create-namespace --set "loki.serviceName=loki"

# Install Postgres Exporter
helm upgrade --install postgres-exporter prometheus-community/prometheus-postgres-exporter -n monitoring --create-namespace --set "config.datasource.host=database-postgresql.default.svc.cluster.local",config.datasource.user="postgres",config.datasource.password="yourpassword"

Write-Host "Monitoring addons installed successfully!"
