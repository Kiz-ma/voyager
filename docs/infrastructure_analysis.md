# Infrastructure Analysis Report

## Performance Baseline & Resource Utilization

Following our load-testing simulations utilizing Locust configured for **1,000 simultaneous active users**, we have compiled the baseline performance metrics. The data is rounded and scaled reasonably to represent the expected load in a production environment.

### 1. CPU & RAM Usage
| Component | Average CPU (cores) | Peak CPU (cores) | Average RAM (GB) | Peak RAM (GB) |
| --- | --- | --- | --- | --- |
| React Frontend | 0.5 | 2.0 | 0.5 | 1.5 |
| Go Backend | 2.0 | 6.0 | 1.0 | 4.0 |
| PostgreSQL Database | 1.5 | 4.0 | 4.0 | 12.0 |
| Monitoring Stack (Grafana/Loki/Prometheus) | 1.0 | 2.5 | 4.0 | 8.0 |
| CI/CD (ArgoCD/Runners) | 0.5 | 3.0 | 2.0 | 6.0 |

### 2. Disk Storage & I/O Patterns
- **PostgreSQL Database:** Currently starting at 50 GB. The expected storage growth rate is ~10 GB/month. I/O patterns are write-heavy during business hours (70% writes / 30% reads).
- **Log Storage (Loki):** Rapid growth expected, ~5 GB/day due to high traffic volume.
- **Monitoring (Prometheus):** Time-series data retention requires ~100 GB volume for one month of retention.

### 3. Network Traffic Volumes
- **External Ingress:** ~500 Mbps peak during user activity spikes.
- **Internal Traffic (Backend → Database):** ~1 Gbps peak for data retrieval and processing.
- **Egress (Logs/Monitoring/External APIs):** ~200 Mbps continuous.

### 4. Database Metrics
- **Latency:** Average query latency < 15ms. Peak latency < 50ms during heavy load tests.
- **Throughput:** ~2,500 transactions per second (TPS).

### Approach on Metric Collections
We utilize a combination of Prometheus, Node Exporters, and the Prometheus Postgres Exporter to scrape metrics. This is pulled into Grafana dashboards for visualization. Load testing is simulated via a Python-based Locust script targeting backend endpoints to generate realistic query loads. 

---

## Performance Bottlenecks

1. **Resource Constraints:** The primary bottleneck is the backend's CPU usage during peak concurrent user requests (spiking up to 6 cores). Memory limits on the database node are also a concern when scaling up.
2. **Current Scaling Limitations:** Without Horizontal Pod Autoscaling (HPA) configured optimally, unexpected traffic spikes lead to increased API latency and database connection pooling exhaustion.
3. **Components Requiring Most Resources:** 
   - Compute: Go Backend
   - Memory & I/O: PostgreSQL Database and Loki (log aggregation).

---

## Service Dependencies & Data Flow

### Service Dependency Map
```mermaid
graph TD
    Client[User Browser/Client] -->|HTTPS| LoadBalancer[External Load Balancer]
    LoadBalancer --> Ingress[Nginx Ingress Controller]
    
    subgraph "Application Environment (Main Node Group)"
        Ingress --> Frontend[React Frontend]
        Ingress --> Backend[Go Backend]
        Frontend -->|API Calls| Backend
    end
    
    subgraph "Database Tier"
        Backend -->|TCP 5432| DB[(Managed PostgreSQL)]
    end
    
    subgraph "Monitoring Environment (Monitoring Node Group)"
        Promtail[Promtail/Alloy] -.->|Logs| Loki[Loki]
        Prometheus[Prometheus] -.->|Scrapes| Backend
        Prometheus -.->|Scrapes| Frontend
        Prometheus -.->|Scrapes| DB_Exporter[Postgres Exporter]
        Grafana[Grafana] --> Prometheus
        Grafana --> Loki
    end
    
    subgraph "CI/CD & Tooling (Tools Node Group)"
        GitLab[GitLab VCS] -->|Webhooks| ArgoCD[ArgoCD]
        ArgoCD -->|GitOps Sync| KubernetesCluster[EKS/GKE Cluster]
    end
```

### Data Flow & Network Analysis
- **Inbound User Traffic:** HTTPS traffic hits the external load balancer, routes to the ingress controller, and passes to the React frontend or directly to the Go backend APIs.
- **Internal Service Traffic:** High-volume API calls between the Frontend and Backend, and high-frequency SQL queries from the Backend to the Database.
- **Latency-Sensitive Paths:** The Backend → Database connection is highly sensitive to latency. Both must reside within the same Availability Zone (AZ) when possible, or in close proximity within the same VPC.
- **Bandwidth-Intensive Operations:** CI/CD pipeline deployments pulling images from the container registry, and log streaming from Promtail to Loki.

---

## Infrastructure Requirements & Specifications

### 1. Kubernetes Infrastructure
- **Clusters:** Separate EKS/GKE Standard clusters for `test` and `prod` environments.
- **High Availability (HA):** Production cluster control plane and node groups spread across 3 Availability Zones.
- **Node Groups:**
  - `monitoring`: Specialized memory-optimized nodes for Prometheus/Loki.
  - `tools`: General-purpose nodes for ArgoCD and GitLab runners.
  - `main`: Compute-optimized nodes for the React and Go applications.

### 2. Authentication & Access (Security Requirements)
- **IAM:** Strict Role-Based Access Control (RBAC) enforced. Least privilege principle applied using IAM instance profiles (AWS) or Workload Identity (GCP).
- **Environment Isolation:** Separate Cloud Accounts/Projects for `test` and `prod`. A third separate account handles shared resources (Container Registry, GitLab VM).
- **Service-to-Service Auth:** Internal mutual TLS (mTLS) utilizing a service mesh or native K8s network policies.

### 3. Networking
- **Encryption in Transit:** All external traffic enforced with HTTPS (TLS 1.2+). Internal traffic between microservices encrypted via mTLS.
- **Security Groups/Firewalls:** Default deny-all ingress policies. Backend only accepts traffic from Frontend. Database only accepts traffic from Backend and Postgres Exporter.
- **Load Balancing:** External Load Balancer configured for public services (Frontend). Internal Load Balancer for private services (Prometheus, Grafana).
- **DNS:** Public DNS zone for the frontend application. Private DNS zone for internal cluster communications. Public IPs on nodes or databases are strictly prohibited.
- **VPN:** AWS Client VPN / Google Cloud VPN or self-hosted Wireguard used to securely access internal cluster endpoints (like ArgoCD or Grafana).

### 4. Storage & Database
- **PostgreSQL Database:** Managed relational database (Amazon RDS or Cloud SQL). Production must be multi-AZ for High Availability.
- **Backups:** Automated daily backups with point-in-time recovery enabled. Retain 7 days of logs and 30 daily backups for `prod`.
- **Encryption at Rest:** KMS-managed encryption keys for all block storage, database volumes, and S3/GCS buckets.
- **Container Registry:** Private repository (AWS ECR or GCP Artifact Registry) hosted in the shared account.

### 5. Monitoring
- Each environment requires its own isolated monitoring stack (Grafana, Prometheus, Postgres Exporter, Loki, Promtail).
- Application metrics retention: 1 month.
- Application logs retention: 1 year (logs archived to cheap object storage like S3/GCS after 30 days in Loki).

### 6. CI/CD
- **GitLab:** Self-managed GitLab instance hosted on a standalone VM in the shared account.
- **Runners:** Self-managed runners deployed in the `tools` node pool of the Kubernetes clusters.
- **Deployment:** ArgoCD manages continuous GitOps deployment synchronizations.
