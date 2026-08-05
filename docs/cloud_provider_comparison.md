# Cloud Provider Comparison (AWS vs. GCP)

## Why AWS and GCP?
Amazon Web Services (AWS) and Google Cloud Platform (GCP) were selected for this comparison primarily due to their commanding market share, extensive ecosystems, and robust documentation. AWS is the industry pioneer, offering the broadest range of services, while GCP excels in Kubernetes orchestration (having invented it) and data analytics. Comparing the two provides a comprehensive look at the leading methodologies in cloud architecture.

---

## Cloud Deployment Models

Understanding the deployment model is essential when mapping our infrastructure to cloud services:

1. **IaaS (Infrastructure as a Service):** The provider gives you raw computing resources (VMs, networks, storage). You manage the OS, runtime, and applications. 
   - *Suitability:* Best for our self-managed GitLab instance and customized Kubernetes clusters (EKS/GKE Standard) where deep control over nodes is required.
2. **PaaS (Platform as a Service):** The provider manages the underlying infrastructure and OS. You just deploy your application data and code.
   - *Suitability:* Best for our Managed PostgreSQL databases (RDS/Cloud SQL) and Container Registries. It eliminates the operational overhead of patching and backups.
3. **SaaS (Software as a Service):** The provider delivers a fully functional application over the internet.
   - *Suitability:* If we were to use GitHub or managed GitLab SaaS instead of hosting our own GitLab instance.

---

## Security Challenges in Cloud Migration

Migrating to the cloud shifts the security paradigm from perimeter-based (on-premises) to identity-based:
- **Shared Responsibility Model:** Unlike on-premises where you own everything, cloud security is shared. The provider secures the *infrastructure*, but you must secure the *data* and *configurations*. Misconfigurations are the leading cause of cloud breaches.
- **Identity and Access Management (IAM):** In a data center, physical security limits access. In the cloud, anyone with valid API keys can provision or destroy resources. Managing IAM roles (Least Privilege) becomes critical.
- **Data Exposure:** S3 buckets or databases can easily be made public by a single wrong toggle.
- **Network Boundaries:** Traditional firewalls are replaced by Security Groups and VPC network policies, which require careful mapping to ensure internal services (like the database) are completely isolated from the public internet.

---

## Service Mapping

| Infrastructure Component | AWS Equivalent | GCP Equivalent |
| --- | --- | --- |
| Kubernetes Cluster | Amazon EKS (Standard) | Google Kubernetes Engine (Standard) |
| Relational Database | Amazon RDS for PostgreSQL | Google Cloud SQL for PostgreSQL |
| Container Registry | Amazon Elastic Container Registry (ECR) | Google Artifact Registry |
| Object Storage (Logs) | Amazon S3 | Google Cloud Storage (GCS) |
| Virtual Machines (GitLab) | Amazon EC2 | Google Compute Engine (GCE) |
| External Load Balancer | AWS Application Load Balancer (ALB) | GCP Global External HTTP(S) Load Balancer |
| Internal Load Balancer | AWS Network Load Balancer (NLB) | GCP Internal TCP/UDP Load Balancer |
| Virtual Network | Amazon VPC | Google Virtual Private Cloud |
| VPN Connectivity | AWS Client VPN | Google Cloud VPN |
| DNS | Amazon Route 53 | Google Cloud DNS |

---

## Free Tier Analysis & Zero-Budget Strategy

Given the strict requirement to minimize costs (targeting zero budget where possible), we must heavily lean on Free Tier offerings.

### AWS Free Tier Limitations
- **EC2:** 750 hours/month of `t2.micro` or `t3.micro` for 12 months.
- **RDS:** 750 hours/month of `db.t3.micro` or `db.t4g.micro`, plus 20GB storage for 12 months.
- **S3:** 5GB of standard storage.
- **EKS:** **NOT free**. The control plane costs ~$73/month regardless of usage.

### GCP Free Tier Limitations
- **Compute Engine:** 1 non-preemptible `e2-micro` VM instance per month (Always Free).
- **GKE:** One Autopilot or Standard cluster control plane fee is waived per billing account (saving ~$73/month). However, the underlying worker nodes still cost money.
- **Cloud SQL:** No always-free tier; very limited trial credits.
- **Artifact Registry:** 0.5 GB of storage per month (Always Free).

### Components That Can Operate Within Free Tier Limits
- **Test Environment Database:** Can run on AWS RDS Free Tier (t3.micro) for the first year.
- **GitLab VM:** Can run on a GCP `e2-micro` (Always Free) or AWS `t2.micro` (12 months), though performance will be heavily degraded for CI pipelines.
- **Storage:** Log storage and container images can easily stay under the 5GB AWS S3 and ECR limits for small development workloads.
- **Constraint:** It is **impossible** to run the production 1000-user Kubernetes infrastructure entirely for free. The Kubernetes nodes required for the monitoring, tools, and main applications will incur compute costs on both platforms. The GCP Free GKE Control Plane provides a slight cost edge over AWS EKS for personal projects.

---

## Pricing Models Comparison (Compute)

1. **On-Demand Pricing:** Pay by the second/hour for active resources.
   - *Trade-off:* Most expensive, but offers maximum flexibility. Best for unpredictable workloads or short-term testing.
2. **Reserved / Committed Use:** Commit to 1 or 3 years of usage for a steep discount (up to 72%).
   - *Trade-off:* Requires upfront capital or strict lock-in. Ideal for the baseline production database and core infrastructure.
3. **Spot / Preemptible Pricing:** Purchase unused cloud capacity at massive discounts (up to 90%), but instances can be terminated by the provider at any time.
   - *Trade-off:* Requires fault-tolerant architecture. Perfect for CI/CD runners and stateless frontend application nodes, but unacceptable for databases.

---

## Supplementary & Hidden Costs

When calculating cloud costs, it is rarely just the compute and storage fees:
1. **Data Transfer (Egress):** Data entering the cloud is usually free, but data leaving the cloud (egress to the internet, or cross-AZ traffic) costs money (approx ~$0.09 per GB). If our backend constantly streams large payloads to users, this will compound.
2. **IP Address Charges:** AWS charges $0.005 per hour for every allocated public IPv4 address, regardless of whether it's attached to a running instance.
3. **Storage Beyond Base Allocation:**
   - **Backups:** Automated RDS snapshots charge for storage beyond the provisioned database size. 30 daily backups will incur notable S3-equivalent storage costs.
   - **Log Accumulation:** Storing 1 year of application logs can result in terabytes of object storage over time.
4. **API Calls:** Operations like S3 `PUT`, `GET`, and KMS cryptographic requests incur micro-charges per 10,000 requests. 
5. **Operational Costs:** The human cost of managing the environment, patching self-hosted GitLab VMs, and monitoring alerts.
