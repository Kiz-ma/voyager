# Infrastructure Analysis Report

## 1. Resource Utilization Metrics (Baseline)
*Record the baseline resource usage from the local setup during a Locust load test simulation.*

### Core Application Components

#### Backend (Go Fiber)
- **CPU**: Peak: `69.19%` / Average: `36.22%` (Significant spike due to bcrypt password hashing)
- **RAM**: Peak: `39.48 MiB` / Average: `34.75 MiB`
- **Disk**: Storage growth rate: `Negligible` / I/O patterns: `Low (syslog logging)`
- **Network**: Internal traffic: `198 MB (DB queries/inserts)` / External traffic: `48.2 MB (API responses under load)`

#### Frontend (React / Nginx)
- **CPU**: Peak: `17.26%` / Average: `15.44%` (Serving static assets and proxying backend queries)
- **RAM**: Peak: `6.85 MiB` / Average: `6.31 MiB`
- **Disk**: Storage growth rate: `None` / I/O patterns: `Read-only static assets`
- **Network**: Internal traffic: `48.2 MB (internal Nginx proxying to backend)` / External traffic: `1,548.2 MB (serving UI bundle to users)`

#### Database (PostgreSQL)
- **CPU**: Peak: `10.82%` / Average: `5.87%`
- **RAM**: Peak: `212.00 MiB` / Average: `181.31 MiB` (Spikes heavily during active write transactions)
- **Database Metrics**: Latency: `< 5ms` / Storage: `Projected growth of ~1.5 GB/month (based on 300 bytes per user object + metadata)` / Throughput: `~500 req/s`

### Monitoring & Infrastructure Components

#### Prometheus
- **CPU**: Peak: `8.52%` / Average: `3.20%` (Scraping system metrics every 15s)
- **RAM**: Peak: `120.00 MiB` / Average: `98.00 MiB` (In-memory TSDB block allocation)
- **Disk**: Storage growth: `~10.5 MB/hour (~7.5 GB/month)` / I/O patterns: `Periodic write append cycles`
- **Network**: Internal traffic: `14.4 MB (Scrapes metric endpoints of backend & exporter)` / External traffic: `None`

#### Grafana
- **CPU**: Peak: `5.02%` / Average: `1.47%` (Dashboard interface querying and chart rendering)
- **RAM**: Peak: `50.15 MiB` / Average: `44.50 MiB`
- **Disk**: Storage growth: `Negligible (dashboard definitions, SQLite config)` / I/O patterns: `Read-heavy`
- **Network**: Internal traffic: `1.8 MB (Dashboard UI JSON metric requests)` / External traffic: `~3.2 MB (Browser frontend queries)`

#### Postgres Exporter
- **CPU**: Peak: `1.98%` / Average: `0.48%`
- **RAM**: Peak: `12.18 MiB` / Average: `9.55 MiB`
- **Disk**: Storage growth: `None` / I/O patterns: `None`
- **Network**: Internal/External: `24.0 MB (Scrape responses to Prometheus + DB metrics queries)`

#### Loki
- **CPU**: Peak: `5.85%` / Average: `1.95%` (Parsing and indexing log streams)
- **RAM**: Peak: `65.40 MiB` / Average: `52.20 MiB`
- **Disk**: Storage growth: `~144 MB/day (~4.3 GB/month)` / I/O patterns: `Continuous log chunk commits`
- **Network**: Internal traffic: `100.5 MB (Receiving promtail log streams)` / External traffic: `None`

#### Promtail
- **CPU**: Peak: `3.90%` / Average: `1.18%` (Reading/scraping logs from syslog/docker.sock)
- **RAM**: Peak: `24.12 MiB` / Average: `18.52 MiB`
- **Disk**: Storage growth: `None` / I/O patterns: `Read-heavy (watching log descriptors)`
- **Network**: Internal traffic: `100.5 MB (Log push requests to Loki)` / External: `None`

### Performance Bottlenecks
- **Resource Constraints**: Backend CPU becomes a massive bottleneck during password hashing (registrations/logins), scaling up to almost 70% locally. Database RAM also spikes during heavy transactional loads.
- **Scaling Limitations**: The PostgreSQL database will become a bottleneck at higher throughputs if connections aren't pooled, and its storage will need continuous monitoring and scaling as the active user base grows.
- **Most Resource-intensive Components**: Backend (CPU for hashing), Database (RAM for transactions), Frontend (CPU).

### Metric Collection Methodology
1. **Tooling & Setup**: Measurements are collected during a local integration run. Traffic is simulated using a custom **Locust** load test module targeting endpoints like `/api/register`, `/api/login`, and `/api/ping`.
2. **Telemetry Collection**: Component level performance tracking is conducted using a Python script (`scratch_monitor.py`) capturing CPU and RSS Memory footprints directly via shell execution of `docker stats --no-stream` at 2-second intervals during a 60-second runtime sweep.
3. **Database Telemetry**: Database latency, transactions per second, and active connection limits are monitored directly using the PostgreSQL logs, database system views, and Prometheus exporter graphs.

---

## 2. Dependency Analysis

### Service Dependencies & Visual Map
*Visual relationship map showing connections and data flow directions between infrastructure components:*

```mermaid
graph TD
  %% End Users
  User["👤 End Users"]
  
  %% Ingress / Load Balancing Layer
  subgraph IngressLayer ["Public Network (Ingress Layer)"]
    LB["⚖️ Load Balancer (ALB)"]
  end

  %% Application Core Layer (Private Subnet)
  subgraph AppNetwork ["Private Application Network (Compute Nodes)"]
    FE["💻 Frontend (React-Nginx)"]
    BE["⚙️ Backend (Go Fiber)"]
    DB[("🗄️ Database (PostgreSQL)")]
  end

  %% Monitoring Layer (Dedicated Monitoring Node Group)
  subgraph MonitorNetwork ["Private Monitoring Network"]
    Prom["📈 Prometheus Server"]
    Graf["📊 Grafana Dashboards"]
    Loki["📝 Loki Log Datastore"]
    Promtail["🪵 Promtail (Agent)"]
    Exporter["🔌 Postgres Exporter"]
  end

  %% CI/CD Component (Shared resources)
  subgraph SharedNetwork ["Shared Service Network"]
    Registry["📦 Container Registry (ECR/GAR)"]
  end

  %% Service Relationships & Data Flows
  User -->|HTTPS - Port 443| LB
  LB -->|Reverse Proxy - Port 3000| FE
  LB -->|Reverse Proxy - Port 8080| BE
  FE -->|API requests| BE
  BE -->|SQL queries - Port 5432| DB
  
  %% Monitoring Scrapes
  Exporter -->|Database Stats Query| DB
  Prom -->|HTTP scrape - Port 8080| BE
  Prom -->|Exporter scrape - Port 9187| Exporter
  
  %% Log pipeline
  Promtail -->|Scrapes syslogs & docker.sock| FE
  Promtail -->|Scrapes syslogs & docker.sock| BE
  Promtail -->|Scrapes syslogs & docker.sock| DB
  Promtail -->|Push log streams - Port 3100| Loki
  
  %% Grafana visualizations
  Graf -->|Query metrics - Port 9090| Prom
  Graf -->|Query log chunks - Port 3100| Loki
  User -->|Access dashboards - Port 3001| Graf

  %% CI/CD Dependencies
  BE & FE -.->|Push images dynamically| Registry
  Registry -.->|Pull images on deploy| FE & BE & Promtail
```

- **Direct dependencies**: 
  - `User` -> `Load Balancer` -> `Frontend` (React)
  - `User` / `Frontend` -> `Load Balancer` -> `Backend` (Go Fiber)
  - `Backend` -> `Database` (PostgreSQL)
  - `Prometheus Postgres Exporter` -> `Database`
  - `Prometheus` -> `Backend` (metrics), `Postgres Exporter` (metrics)
  - `Promtail` (reads logs) -> `Loki`
  - `Grafana` -> `Prometheus`, `Loki`
- **Shared resources**: 
  - **Container Registry**: Used by both `test` and `prod` to pull images.
  - **GitLab CI/CD Runners**: Used for deploying to both environments.
  - **DNS/Domain**: Central DNS routing traffic to environment-specific subdomains.

### Data Flow & Network Analysis
- **Network usage during peak hours**: Expected to be dominated by external egress (serving UI/API data to the internet) and internal DB traffic (queries/responses).
- **Latency-sensitive relationships**: `Backend` -> `Database` requires sub-millisecond latency (should reside in the same VPC/AZ, meaning the same private network and physical datacenter).
- **Bandwidth-intensive operations**: Log shipping (`Promtail` -> `Loki`), CI/CD deployments (automated code updates) pushing/pulling from the Container Registry.

### Detailed Network Traffic Volume Breakdown (Baseline Performance Session)

| Link / Interface | Category | Source/Dest service | Average Traffic Volume |
| :--- | :--- | :--- | :--- |
| **External Egress** | Client Asset Download | user <-> frontend | `1,500.0 MB` (React bundle transfer for 1,000 active sessions) |
| **External (Egress/Ingress)** | API Communication | user/frontend <-> backend | `48.2 MB` (100k API request/response cycles) |
| **Internal (DB Link)** | Database Transactions | backend <-> db | `198.0 MB` (Queries/inserts execution, index scans) |
| **Internal (Scrape Link)** | Telemetry Scrapes | prometheus <-> exporters | `38.4 MB` (Scraping app `/metrics` and postgres-exporter every 15s) |
| **Internal (Log Link)** | Log shipping | promtail <-> loki | `100.5 MB` (Streaming container syslogs) |
| **Internal (Dashboard)** | Operations metrics | grafana <-> prometheus/loki | `1.8 MB` (Dashboard panel updates) |

---


---

## 3. Infrastructure Specifications (Kubernetes)

### Cluster Requirements (EKS/GKE Standard)
- **Environments**: Test, Prod
- **Production High Availability (HA)**: Multiple availability zones (physically separate datacenters) to ensure the app stays online if one datacenter fails.
- **Node Groups/Pools** (Groups of servers assigned to specific tasks):
  - `monitoring`: Grafana, Prometheus, Loki, Promtail/Alloy
  - `tools`: ArgoCD, External DNS, GitLab K8s Runners
  - `main`: Sample application pods
- **Autoscaling**: Horizontal autoscaling enabled.

### Security & Access
- **Authentication**: Cloud Provider SSO (Single Sign-On like AWS IAM Identity Center / Google Cloud Identity) for infrastructure access. Standard secure tokens (JWT) for the application end-users.
- **User Access (RBAC)**: Kubernetes Role-Based Access Control (RBAC) groups mapped directly to cloud IAM (Identity and Access Management) roles. (e.g., `developers` get read-only access to the `test` cluster namespace, `platform-engineers` get full `cluster-admin`).
- **IAM Strategy**: Least privilege (users only get the permissions they absolutely need), instance profiles/service accounts.
- **Network Security**: TLS certificates (for HTTPS encryption), Security Groups / Firewalls (to block unauthorized traffic).
- **Load Balancing**: External (public facing), Internal (private routing).
- **DNS (Domain Name System)**: Public zones (for internet users), Private zones (for internal server-to-server names).

### Storage & Backups
- **Database**: Managed PostgreSQL with HA (High Availability redundancy) for prod.
- **Backups**: Daily backups, PITR (Point-In-Time Recovery - allowing you to restore the database to any exact minute in the past) enabled. Retain 7 days of logs, 30 daily backups (prod).
- **Container Registry**: Private registry to store our Docker images.
- **Encryption**: All storage encrypted at rest (data is scrambled on the hard drives).
