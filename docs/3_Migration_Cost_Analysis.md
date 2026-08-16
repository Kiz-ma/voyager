# Migration Cost Analysis: AWS vs. GCP

## 1. Full Cloud Implementation Monthly Cost Estimate (European Region)

### AWS Total Monthly Cost: `$781.80` (Official Estimate)
- **Official AWS Pricing Calculator Estimate:** [AWS Cost Estimate Link](https://calculator.aws/#/estimate?id=0883118dce09502774d08d15d5cde13a3dcb51e1)
- **Compute (EKS, EC2)**: `~$479` (Includes $146.00 for 2x EKS clusters using [AWS EKS Pricing](https://aws.amazon.com/eks/pricing/) [$0.10/hr per control plane], and $332.60 for EC2 nodes [8x `t3.medium` On-Demand compute + storage: $280.38, and 3x `t3.medium` Spot compute + storage: $52.22] using [AWS EC2 On-Demand Pricing](https://aws.amazon.com/ec2/pricing/on-demand/) and [AWS EC2 Spot Pricing](https://aws.amazon.com/ec2/spot/pricing/))
- **Storage (EBS, S3)**: `~$0` (EBS storage is grouped directly with EC2 instance pricing in the AWS estimate; S3 storage for ~4.3GB Loki logs costs $0.10 based on [AWS S3 Pricing](https://aws.amazon.com/s3/pricing/) [$0.023/GB-month])
- **Database (RDS)**: `~$136` (Includes $118.96 for Prod `db.t3.medium` Multi-AZ PostgreSQL [compute + 20GB Multi-AZ gp3 storage] and $17.14 for Test `db.t3.micro` Single-AZ PostgreSQL [compute + 20GB Single-AZ gp3 storage] based on [AWS RDS PostgreSQL Pricing](https://aws.amazon.com/rds/postgresql/pricing/))
- **Network (VPC, NAT, ALB, Egress)**: `~$167` (Includes $40.88 for 2x ALBs based on [AWS ALB Pricing](https://aws.amazon.com/elasticloadbalancing/pricing/), $117.12 for 3x NAT Gateways [hourly + processing fee for ~250GB NAT traffic] based on [AWS VPC NAT Pricing](https://aws.amazon.com/vpc/pricing/), and $9.00 for 200GB internet egress [first 100GB free, remaining 100GB at $0.09/GB] based on [AWS Data Transfer Pricing](https://aws.amazon.com/ec2/pricing/on-demand/#Data_Transfer))
- **Other (ECR, Route53, etc.)**: `$0` (Fits mostly in free tiers/negligible)

### GCP Total Monthly Cost: `$566.25` (Official Estimate)
- **Official GCP Pricing Calculator Estimate:** [GCP Cost Estimate Link](https://cloud.google.com/products/calculator/estimate-preview/CiQzMzg2Yjk3OS05YTI3LTQ0NDctOTkzMy0zZjJjZjU3NWY3ZTIQAQ%3D%3D)
- **Compute (GKE, Compute Engine)**: `~$338` (Includes $73.00 for GKE control planes [1 regional/zonal free cluster, 1 paid zonal cluster at $0.10/hr] based on [GCP GKE Pricing](https://cloud.google.com/kubernetes-engine/pricing), and $264.75 for `e2-medium` nodes based on [GCP VM Instance Pricing](https://cloud.google.com/compute/all-pricing): 8x on-demand at $0.0369/hr plus boot disks, and 3x spot at $0.011/hr plus boot disks)
- **Storage (Persistent Disk, Cloud Storage)**: `~$9` (Includes $8.80 for 220GB standard persistent disk storage across 11 nodes [20GB per node] based on [GCP Persistent Disk Pricing](https://cloud.google.com/persistent-disk/pricing/) [$0.040/GB-month], and $0.10 for GCS based on [GCP Cloud Storage Pricing](https://cloud.google.com/storage/pricing) [$0.020/GB-month] for ~5GB Loki logs)
- **Database (Cloud SQL)**: `~$179` (Includes $168.28 for Prod Custom HA 2vCPU/4GB PostgreSQL [compute: (2 × $0.0413 + 4 × $0.0070) × 2 (HA factor) = $0.2212/hr × 730 hrs = $161.48 + storage: 20GB HA SSD at $0.340/GB = $6.80] and $11.07 for Test `db-f1-micro` Single-zone PostgreSQL [compute: $0.0086/hr × 730 hrs = $6.28 + storage: 20GB Single-zone SSD at $0.170/GB = $3.40] based on [GCP Cloud SQL Pricing](https://cloud.google.com/sql/pricing))
- **Network (VPC, Cloud NAT, LB, Egress)**: `~$49` (Includes $19.85 for Cloud Load Balancing forwarding rule at $0.025/hr + processing based on [GCP Load Balancing Pricing](https://cloud.google.com/load-balancing/pricing), $29.21 for 1x Cloud NAT Gateway [hourly: $0.045/hr + $0.045/GB for 250GB NAT-processed traffic] based on [GCP Cloud NAT Pricing](https://cloud.google.com/vpc/network-pricing#nat-pricing), and $0.00 for Standard Tier egress [200GB free tier coupon/allowance perpetually] based on [GCP Egress Network Pricing](https://cloud.google.com/vpc/network-pricing#internet-egress))
- **Other (Artifact Registry, Cloud DNS, etc.)**: `$0` (Fits in free tiers)

---

## 2. Estimation Methodology & Mathematical Calculations
*The exact formulas used to derive the estimated pricing and traffic limits.*

### A. Compute Cost Calculation (730 Hours/Month)
Cloud providers standardize a billing month as **730 hours**.
- **AWS On-Demand Compute:** 8 total `t3.medium` nodes × $0.0456/hr × 730 hours = **$266.30/mo**.
- **AWS Spot Compute:** 3 total `t3.medium` nodes × $0.015/hr × 730 hours = **$32.85/mo**.
- **GCP On-Demand Compute:** 8 total `e2-medium` nodes × $0.0369/hr × 730 hours = **$215.50/mo**.
- **GCP Spot Compute:** 3 total `e2-medium` nodes × $0.011/hr × 730 hours = **$24.09/mo**.

### B. Egress Traffic Calculation (200 GB/Month)
We calculate egress based on Daily Active Sessions rather than peak load test throughput to estimate realistic monthly costs.
- **Payload Size:** Initial React frontend load (~1.5 MB) + typical API JSON responses over a session (~0.5 MB) = **~2 MB per session**.
- **Daily Traffic:** Assuming 3,000 daily active user sessions: `3,000 sessions × 2 MB = 6,000 MB (6 GB) / day`.
- **Monthly Traffic:** `6 GB/day × 30 days = 180 GB / month`.
- **We round this up to a flat **200 GB/month** safe buffer to account for unoptimized images and external API webhooks.
*(Note: Ingress traffic, such as users uploading data to the platform, is 100% free on both AWS and GCP and is excluded from these calculations).*

---

## 3. Infrastructure Component Sizing Decisions
*Explain the infrastructure sizing decisions and potential scaling requirements.*
- **Development/Test Environment**: Scaled down to a single availability zone (single datacenter) for the Database and Kubernetes cluster, utilizing spot instances (discounted, temporary servers) for CI/CD runners to minimize costs. Nodes are `t3.medium`/`e2-medium` (2vCPU, 4GB RAM) to adequately run the memory-heavy monitoring stack without crashing from running out of memory (OOM).
- **Production Environment**: High Availability (HA) is critical. Servers are spread across at least 2 Availability Zones (physically separate datacenters). The `main` backend group runs 4x `t3.medium` instances to handle the 70% CPU spikes observed during registration/login password encryption load tests. The Database is deployed in Multi-AZ/Regional HA mode to survive any single datacenter failures.
- **Post-Launch Optimization (Autoscaling)**: The 4-node estimate represents the maximum capacity needed for "launch day hype" (high registration volume). Once traffic normalizes, Kubernetes Autoscalers will dynamically turn off idle servers. During average days, the `main` node group will automatically scale down to 2 nodes (saving ~$66/month on AWS and ~$54/month on GCP).

---

## 4. Data Transfer Costs
*Calculated based on documented traffic patterns and load test benchmarks.*
- **Internal Data Transfer (198 MB load-test DB traffic)**: 
  - **Single-AZ (Test/Dev)**: 100% free on both AWS and GCP since the backend and database reside in the same zone.
  - **Multi-AZ (Production)**: Backend pods communicating with the active DB primary in a different zone incur cross-AZ fees ($0.02/GB bidirectional on AWS; $0.01/GB on GCP). For the 198 MB (~0.2 GB) observed under load, the cost is less than half a cent ($0.004). Even scaling this to a high-use month of 50 GB of cross-zone DB traffic, the cost remains negligible at ~$1.00/mo.
- **External Egress (48.2 MB load-test API response traffic)**: 
  - Charged at standard outbound rates once free tiers are exceeded. Under load testing, the 48.2 MB of API response egress is **100% free** on both providers since it is far below the perpetual free allowances (100 GB/month on AWS; 200 GB/month Standard Tier on GCP).
- **Cross-AZ Replication Sync**: Multi-AZ primary-to-secondary DB mirroring is estimated at ~$5.00/mo to sync states across availability zones based on [AWS Data Transfer](https://aws.amazon.com/ec2/pricing/on-demand/#Data_Transfer) and [GCP Intra-Region Egress](https://cloud.google.com/vpc/network-pricing#intra-region-egress).

---

## 5. Evaluation and Conclusion
*Explain the benefits and drawbacks of full cloud implementation based on this analysis.*
- **Benefits**: Turn-key High Availability (automatic failover if a datacenter goes down), infinitely scalable storage (S3/GCS) for our logs, and automatic scaling to handle traffic spikes without manual intervention.
- **Drawbacks (Cost/Complexity)**: Significant monthly Operational Expenses (~$566-$782) compared to a single physical server, primarily driven by managed service fees (like NAT Gateways for security, and Kubernetes control planes) and redundant backup resources that sit idle during off-peak hours.

---

## 6. Financial Cost Structures: CapEx vs. OpEx
*Explain the differences between Capital Expenditure (CapEx) and Operational Expenditure (OpEx) in a cloud computing context.*

- **CapEx (Capital Expenditure)**: Money spent upfront by a company to acquire, upgrade, and maintain physical assets (e.g., buying servers, building datacenters, UPS batteries, network routers). These are long-term assets depreciated over 3-5 years.
- **OpEx (Operational Expenditure)**: Ongoing, day-to-day operational costs of running a business (e.g., utility bills, SaaS subscriptions, cloud host usage). You pay only for what you consume during a billing cycle.
- **Migration Impact**: Shifting to AWS or GCP transitions the infrastructure model from a **CapEx-heavy** model (massive cash investment upfront to buy server clusters that might sit idle most of the time) to a flexible **OpEx-only** model (paying hourly or by the second for compute nodes). This allows the company to size services exactly to current traffic volumes, reducing wasted capital.

---

## 7. CI/CD Pipeline & Deployments Network Traffic Volumes
*Document the calculated network traffic volumes for CI/CD pipelines, image registry builds, and git synchronization.*

To estimate realistic pipeline costs, calculations are based on an average of **50 active build/deployment pipelines** per day:

### A. Git Checkouts & Code Clones
- **Git checkout size**: ~35 MB (complete code repo + files).
- **Daily Checkout Traffic**: `50 pipelines/day × 35 MB = 1.75 GB / day`.
- **Monthly Checkout Traffic**: `1.75 GB × 30 days = 52.5 GB / month`.

### B. Container Registry Communication (ECR/GAR Pushes and Pulls)
- **Image build sizes**: Frontend React (~30 MB compiled) + Backend Go (~15 MB binary compile) = **45 MB total build footprint**.
- **Container pushes (to registry)**: 50 builds/day × 45 MB = `2.25 GB / day`.
- **Container pulls (to Kubernetes nodes on deployment)**: Assuming average 10 code deployments/day pushed to the clusters, with 6 target nodes pulling the updated image: `10 deployments × 6 nodes × 45 MB = 2.70 GB / day`.
- **Monthly Registry Volume**: `(2.25 GB + 2.70 GB) × 30 days = 148.5 GB / month`.

### C. ArgoCD Config Sync & Kubernetes API traffic
- **ArgoCD polling/sync volume**: Git repository updates are small text commits (~10 KB payload per sync check).
- **Monthly GitOps Sync Volume**: `~500 sync actions/month × 10 KB = Negligible (< 10 MB / month)`.

### Total Monthly CI/CD Network Traffic Volume: `~201.0 GB / month`
*(Note: Internal network routing within the same AWS/GCP region ensures registry pulls/pushes don't incur data egress charges, but NAT Gateway processing fees will apply if traffic crosses public internet interfaces).*

---

## 8. Official Cloud Provider Pricing Documentation Reference Directory
All pricing calculations and rates in this report are sourced directly from the official cloud provider billing documentation listed below:
- **Compute (AWS EKS & EC2)**: [AWS EKS Pricing](https://aws.amazon.com/eks/pricing/) | [AWS EC2 On-Demand Pricing](https://aws.amazon.com/ec2/pricing/on-demand/) | [AWS EC2 Spot Pricing](https://aws.amazon.com/ec2/spot/pricing/)
- **Compute (GCP GKE & GCE)**: [GCP GKE Pricing](https://cloud.google.com/kubernetes-engine/pricing) | [GCP VM Instances Pricing](https://cloud.google.com/compute/all-pricing)
- **Database Services**: [AWS RDS PostgreSQL Pricing](https://aws.amazon.com/rds/postgresql/pricing/) | [GCP Cloud SQL Pricing](https://cloud.google.com/sql/pricing)
- **Storage Services**: [AWS EBS Storage Pricing](https://aws.amazon.com/ebs/pricing/) | [AWS S3 Storage Pricing](https://aws.amazon.com/s3/pricing/) | [GCP Persistent Disk Pricing](https://cloud.google.com/persistent-disk/pricing) | [GCP Storage pricing](https://cloud.google.com/storage/pricing)
- **Networking & Data Transfer**: [AWS VPC and NAT Gateway Pricing](https://aws.amazon.com/vpc/pricing/) | [AWS Elastic Load Balancing Cost](https://aws.amazon.com/elasticloadbalancing/pricing/) | [GCP Network & Cloud NAT Routing](https://cloud.google.com/vpc/network-pricing) | [GCP Load Balancing Cost](https://cloud.google.com/load-balancing/pricing)

