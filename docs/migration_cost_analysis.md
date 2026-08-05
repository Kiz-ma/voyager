# Migration Cost Analysis

## CapEx vs. OpEx in Cloud Computing
Before diving into the numbers, it is crucial to understand the fundamental financial shift that occurs during a cloud migration:
- **CapEx (Capital Expenditure):** This is the traditional on-premises model. You purchase physical servers, racks, and networking equipment upfront. This requires massive initial investment and forces you to guess your maximum capacity needs years in advance, often leading to underutilized idle hardware.
- **OpEx (Operational Expenditure):** This is the cloud computing model. You pay only for the resources you consume on a monthly or hourly basis. There are no upfront hardware costs. This model offers high financial flexibility, allowing you to scale up during peak traffic and scale down (saving money) when demand is low.

## Full Cloud Implementation Benefits & Drawbacks

**Benefits:**
- **Agility & Speed:** Resources can be provisioned in minutes rather than weeks.
- **Global Reach:** Applications can be deployed closer to users across the world, reducing latency.
- **High Availability (HA):** Built-in multi-AZ capabilities (like multi-AZ RDS) ensure that if a data center burns down, the application remains online seamlessly. The benefit of HA is near-100% uptime for end users; the drawback is that it essentially doubles your infrastructure costs.

**Drawbacks:**
- **Cost Spiraling:** Without proper governance, idle resources can quietly accumulate massive OpEx bills.
- **Vendor Lock-in:** Utilizing highly specific managed services makes it difficult to migrate away later.
- **Network Egress Costs:** Moving data *into* the cloud is free, but moving data *out* can be unexpectedly expensive.

---

## Monthly Cost Estimate (AWS vs. GCP)

The following estimations are based on an active production environment capable of supporting 1,000 simultaneous active users, factoring in High Availability (HA) requirements. 

*(Estimates use On-Demand Pricing for a standard 730-hour month, ignoring Free Tier which is only applicable for testing).*

### 1. Amazon Web Services (AWS)

| Component Category | Service | Specs / Usage | Estimated Monthly Cost |
| --- | --- | --- | --- |
| **Compute** | EKS Control Plane | Standard Cluster | $73.00 |
| | EKS Worker Nodes | 4x `t3.large` (2 vCPU, 8GB RAM) | $245.28 |
| | GitLab CI/CD VM | 1x `t3.medium` (2 vCPU, 4GB RAM) | $30.66 |
| **Storage** | RDS (PostgreSQL) | Multi-AZ `db.m5.large` (2 vCPU, 8GB) | $257.00 |
| | RDS Storage & Backups | 100 GB gp3 + 200 GB Backup | $31.00 |
| | S3 (Log Storage) | 1 TB Standard Storage | $23.00 |
| | ECR (Images) | 50 GB | $5.00 |
| **Network** | App Load Balancer | 1 ALB + Data Processing | $25.00 |
| | Data Transfer (Egress) | ~5 TB outward traffic/month | $450.00 |
| | Public IPs & NAT | 3 Public IPs + NAT Gateway | $45.00 |
| **Total (AWS)** | | | **~$1,184.94** |

### 2. Google Cloud Platform (GCP)

| Component Category | Service | Specs / Usage | Estimated Monthly Cost |
| --- | --- | --- | --- |
| **Compute** | GKE Control Plane | Standard Cluster | $73.00 |
| | GKE Worker Nodes | 4x `e2-standard-2` (2 vCPU, 8GB RAM) | $195.64 |
| | GitLab CI/CD VM | 1x `e2-medium` (2 vCPU, 4GB RAM) | $24.46 |
| **Storage** | Cloud SQL (Postgres) | HA `db-custom-2-8192` | $205.00 |
| | Cloud SQL Storage | 100 GB SSD + 200 GB Backup | $33.00 |
| | Cloud Storage (Logs) | 1 TB Standard Storage | $20.00 |
| | Artifact Registry | 50 GB | $5.00 |
| **Network** | External HTTP LB | 1 Load Balancer + Data | $22.00 |
| | Data Transfer (Egress) | ~5 TB outward traffic/month | $425.00 |
| | Cloud NAT & IPs | Standard NAT usage | $40.00 |
| **Total (GCP)** | | | **~$1,043.10** |

---

## Data Transfer & Hidden Costs Analysis

Data transfer costs are heavily based on our documented traffic patterns. A 1000-user concurrent application streaming API responses and assets is estimated to generate ~5 TB of egress traffic per month. At an average of $0.085 - $0.09 per GB, **egress traffic alone accounts for nearly 40% of the total monthly bill.**

**Other Potential Hidden Costs:**
- **Cross-AZ Traffic:** In AWS, traffic between nodes in different Availability Zones (e.g., a backend pod in AZ-A querying the database in AZ-B) costs $0.01/GB.
- **Log Accumulation:** Storing 1 year of application logs. While 1 TB is cheap now, it will grow linearly if lifecycle policies (auto-deletion or moving to Glacier cold storage) are not implemented.
- **Monitoring API Calls:** CloudWatch or Google Cloud Operations API calls can accumulate micro-charges if custom metrics are published at high frequency.

---

## Official Pricing References
To recalculate these estimates or verify exact regional pricing, please consult the official documentation:
- **AWS:** [AWS Pricing Calculator](https://calculator.aws/#/)
- **GCP:** [Google Cloud Pricing Calculator](https://cloud.google.com/products/calculator)
