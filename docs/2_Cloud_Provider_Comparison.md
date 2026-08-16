# Cloud Provider Comparison: AWS vs. GCP

## 1. Service Mapping
*Map each infrastructure component to equivalent services for both cloud providers.*

| Infrastructure Component | AWS Service | GCP Service |
| :--- | :--- | :--- |
| **Compute (Sample App)** | EKS (Standard) | GKE (Standard) |
| **Database** | Amazon RDS for PostgreSQL | Cloud SQL for PostgreSQL |
| **Storage (Database, Logs)** | EBS (Elastic Block Store - hard drives) / S3 (Simple Storage Service - file storage) | Persistent Disk / Cloud Storage |
| **Network** | VPC (Virtual Private Cloud - private network), NAT Gateway, Security Groups | VPC, Cloud NAT, Firewall Rules |
| **Load Balancing (distributing traffic)** | ALB / NLB (Application / Network Load Balancers) | Cloud Load Balancing |
| **VPN / Connectivity** | AWS Client VPN / Site-to-Site | Cloud VPN |
| **Container Registry (where we store app code)** | Amazon ECR (Elastic Container Registry) | Google Artifact Registry |
| **DNS (routing web addresses)** | Route 53 | Cloud DNS |
| **Monitoring/Logging (if using cloud native)** | CloudWatch (N/A for this project as self-hosted monitoring is required) | Cloud Logging/Monitoring (N/A) |
| **CI/CD (Automated code deployment)** | GitLab on EC2 / EKS | GitLab on Compute Engine / GKE |

---

## 2. Free Tier Analysis
*List free tier limitations and durations.*

### AWS Free Tier
- **Limitations & Duration**: EC2 (750 hours/month of `t2.micro` or `t3.micro` basic servers based on [AWS Free Tier EC2](https://aws.amazon.com/free/)), RDS (750 hours/month of `db.t3.micro` database + 20GB storage), ALB Load Balancers (750 hours/month) for the **first 12 months only**. EKS (Kubernetes Control Plane - the brain of the cluster) has **no free tier** ($0.10/hour based on [AWS EKS Pricing](https://aws.amazon.com/eks/pricing/)). 
- **Usage Caps**: ECR gives 500MB/month free. Data Egress (data sent to the internet) is 100GB/month free perpetually.
- **Components operating within free tier**: Our baseline backend/frontend could run on a `t3.micro`, but our required **Monitoring stack (Loki/Prometheus) and 3 K8s node groups** will immediately exceed the RAM limits of the free tier and require larger nodes outside the free tier.

### GCP Free Tier
- **Limitations & Duration**: Compute Engine (1 `e2-micro` instance/month in specific US regions based on [GCP Free Tier Compute](https://cloud.google.com/free)) free perpetually. GKE provides **one free zonal cluster control plane** per billing account saving $73/month compared to AWS based on [GCP GKE Pricing](https://cloud.google.com/kubernetes-engine/pricing). Cloud SQL (PostgreSQL) has **no free tier**. Cloud Load Balancing has **no free tier**.
- **Usage Caps**: Artifact Registry gives 0.5GB free. Data Egress (Standard Tier) gives 200GB/month free perpetually.
- **Components operating within free tier**: Only the GKE Zonal cluster control plane and basic Egress will fit within the free tier. The compute nodes and PostgreSQL database will immediately incur costs.

---

## 3. Pricing Model Comparison
*Explain trade-offs between pricing models based on the use case.*

### On-Demand Pricing
- **AWS**: High flexibility, pay-by-the-second, but the most expensive rate. Best for the `test` environment where workloads might be spun up and down.
- **GCP**: Pay-by-the-second with no upfront commitment. Similarly expensive, but GCP automatically applies "Sustained Use Discounts" (up to 30%) on resources that run all month.

### Spot / Preemptible Pricing
- **AWS (Spot)**: Up to 90% discount on EC2 servers, but instances can be terminated by AWS with a 2-minute warning if they need the capacity back. Excellent for the `test` environment and the `tools` (CI/CD automated deployment runners) node group.
- **GCP (Spot/Preemptible)**: Up to 91% discount. Preemptible instances last a maximum of 24 hours. Spot instances have no duration limit but can still be terminated anytime. Great for stateless workloads (workloads that don't need to save data locally).

### Reserved / Committed Use
- **AWS (Reserved Instances / Savings Plans)**: 1 or 3-year commitment yields up to 72% discount. Best for the `prod` environment's `main` and `monitoring` node groups, and the Prod RDS database, as they must run 24/7.
- **GCP (Committed Use Discounts)**: 1 or 3-year commitment yields up to 57-70% discount. Same use-case as AWS; essential for long-term production predictability.

---

## 4. Supplementary / Hidden Costs
*Identify additional operational costs.*

- **Data Transfer (Ingress/Egress)**: Ingress is free. Egress to the internet costs ~$0.09/GB on AWS (beyond the perpetual 100GB/month free tier, based on [AWS Data Transfer Pricing](https://aws.amazon.com/ec2/pricing/on-demand/#Data_Transfer)) and ~$0.08/GB on GCP (beyond the perpetual 200GB/month Standard Tier free tier, based on [GCP network egress pricing](https://cloud.google.com/vpc/network-pricing#internet-egress)). Cross-AZ traffic (since Prod is High Availability) costs $0.01/GB in both directions between AZs on AWS and GCP.
- **Storage Beyond Base Allocation (Backups, log accumulation)**: RDS/Cloud SQL automated backups consume storage. Loki logs stored in S3/GCS will incur storage and PUT/GET request costs.
- **IP Address Charges (Public IPs)**: Both AWS and GCP charge ~$0.005/hour for in-use Public IPv4 addresses on NAT Gateways and Load Balancers (based on [AWS Public IPv4 Pricing](https://aws.amazon.com/vpc/pricing/) and [GCP Public IP Pricing](https://cloud.google.com/vpc/network-pricing#ip-address-pricing)).
- **Load Balancing and DNS Costs**: ALB/Cloud Load Balancing have a fixed hourly fee (~$16.43/month per ALB and ~$18.25/month per GCP LB forwarding rule group) PLUS usage fees based on data processed (LCUs) (based on [AWS ELB Costs](https://aws.amazon.com/elasticloadbalancing/pricing/) and [GCP LB Costs](https://cloud.google.com/load-balancing/pricing)). Route53/Cloud DNS charge per hosted zone and per million queries.
- **API Calls and Request Pricing**: S3/Cloud Storage charge per 1000 PUT/GET requests (relevant for Loki storing logs chunks) (based on [AWS S3 Pricing](https://aws.amazon.com/s3/pricing/) and [GCP Storage Pricing](https://cloud.google.com/storage/pricing)).
- **Required Management Services**: NAT Gateways (required since nodes cannot have public IPs) cost ~$32.85/month fixed hourly fee per NAT gateway on both clouds ($0.045/hour) + data processing fees ($0.045/GB) based on [AWS NAT Gateway Pricing](https://aws.amazon.com/vpc/pricing/) and [GCP Cloud NAT Pricing](https://cloud.google.com/vpc/network-pricing#nat-pricing). EKS Control plane costs $73.00/month on AWS. GKE Control plane costs $73.00/month on GCP (with 1 zonal cluster control plane free per billing account).

---

## 5. Cloud Deployment Models (IaaS, PaaS, SaaS)
*Explain the differences between IaaS, PaaS, and SaaS, and map which model best suits different infrastructure components.*

### Model Comparison & Key Differences
- **IaaS (Infrastructure as a Service)**: Provider hosts physical infrastructure (servers, network, storage). You manage the Operating System, runtime, middleware, data, and application. It offers the highest control but requires the most operational effort.
- **PaaS (Platform as a Service)**: Provider hosts physical infrastructure AND manages the OS, runtime, system patching, and scaling. You only manage database schemas, configurations, and core application code. It cuts maintenance overhead dramatically.
- **SaaS (Software as a Service)**: Fully packaged and managed user application running on the provider's cloud. You manage only account configs, logins, and users. Zero code or infrastructure maintenance is required.

### Deployment Model Suitability Mapping

| Infrastructure Component | Best Suit-Model | AWS / GCP Service | Suitability Justification |
| :--- | :--- | :--- | :--- |
| **K8s Node pools (`main`, `tools`, `monitoring`)** | **IaaS** | EC2 Nodes / Compute Engine | Requires low-level operating system controls (CPU, memory profiles, custom daemonsets) to execute specialized system monitoring tools (Promtail/Alloy) and custom docker engines. |
| **Container Registry** | **PaaS** | ECR / Artifact Registry | Managed storage/retrieval is sufficient; no custom host management is required to host artifacts. |
| **Relational Database** | **PaaS** | RDS / Cloud SQL | Relational databases require complex high-availability setups, automated daily backups, and point-in-time recovery. PaaS handles automatic failovers and server patching, reducing risk of database downtime. |
| **CI/CD Platform** | **SaaS / PaaS** | GitLab Hosted | Utilizing GitLab SaaS saves team engineering time otherwise spend installing, maintaining, and updating the central repository servers. |
| **Monitoring Stack (Grafana, Prometheus, Loki)** | **IaaS (Self-hosted on K8s)** | Kubernetes Pods | Self-hosted monitoring stack provides maximum flexibility, handles local network statistics scraping directly inside the cluster, and avoids expensive cloud provider egress monitoring charges. |

---

## 6. Official Pricing Documentation References
- AWS Pricing Calculator: [https://calculator.aws/](https://calculator.aws/) (Project AWS Estimate: [https://calculator.aws/#/estimate?id=0883118dce09502774d08d15d5cde13a3dcb51e1](https://calculator.aws/#/estimate?id=0883118dce09502774d08d15d5cde13a3dcb51e1))
- GCP Pricing Calculator: [https://cloud.google.com/products/calculator](https://cloud.google.com/products/calculator) (Project GCP Estimate: [https://cloud.google.com/products/calculator/estimate-preview/CiQzMzg2Yjk3OS05YTI3LTQ0NDctOTkzMy0zZjJjZjU3NWY3ZTIQAQ%3D%3D](https://cloud.google.com/products/calculator/estimate-preview/CiQzMzg2Yjk3OS05YTI3LTQ0NDctOTkzMy0zZjJjZjU3NWY3ZTIQAQ%3D%3D))
- AWS EKS Pricing: [https://aws.amazon.com/eks/pricing/](https://aws.amazon.com/eks/pricing/)
- GCP GKE Pricing: [https://cloud.google.com/kubernetes-engine/pricing](https://cloud.google.com/kubernetes-engine/pricing)
- AWS Free Tier: [https://aws.amazon.com/free/](https://aws.amazon.com/free/)
- GCP Free Tier: [https://cloud.google.com/free](https://cloud.google.com/free)

