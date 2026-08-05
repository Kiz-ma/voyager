# Risk Assessment & Management Plan

Migrating to the cloud introduces unique financial and operational risks. Without physical hardware limits, resources can scale infinitely—and so can the billing. This document outlines the strategies to mitigate these risks.

---

## 1. Cost Management Controls

Our approach to cost control relies on strict visibility and automated guardrails:
- **Billing Alerts:** We will implement AWS Budgets or GCP Budget Alerts configured at 50%, 80%, and 100% of our expected monthly spend (e.g., $1,000/mo). Alerts will notify the DevOps Slack channel and trigger an email to the administrative team.
- **Cost Allocation Reporting:** Cloud billing dashboards will be reviewed weekly. By categorizing spend by service and environment, we can detect anomalies early.
- **Zero-Budget Testing Constraint:** For personal and development environments, hard quotas will be set to ensure the infrastructure cannot exceed Free Tier limits (e.g., locking EC2 instance types to `t2.micro` only).

## 2. Resource Optimization Strategy

The impact of resource optimization on costs cannot be overstated. A single over-provisioned node can waste hundreds of dollars a month. 
- **Free Tier Maximization:** Development and testing environments will exclusively use Free Tier eligible databases and compute nodes.
- **Right-Sizing:** We will monitor Prometheus metrics for 30 days post-migration. If average CPU utilization on the `main` node group is below 20%, we will downsize the instances to save costs.
- **Spot Instances:** We will utilize Spot/Preemptible instances for the `tools` node pool (GitLab Runners) and stateless frontend pods, cutting compute costs for these components by up to 80%.

### Automated Cleanup Policies
- **Off-Hours Shutdown:** The `test` Kubernetes cluster and its associated RDS database will be automatically scaled down to zero (or shut down) between 8:00 PM and 8:00 AM, and on weekends. This alone reduces dev costs by ~65%.
- **Log Archival:** A lifecycle policy on the S3/GCS bucket will automatically transition Loki logs older than 30 days to cold storage (Glacier/Archive) and delete logs older than 1 year.
- **Image Pruning:** An automated script will delete ECR/Artifact Registry container images that are not tagged `latest` and are older than 90 days.

## 3. Risk Mitigation Approach

Things rarely go as planned during a migration. Our approach to mitigating operational risks includes:
- **Testing Methodology:** We will utilize a "Shadow Deployment" strategy. Real user traffic will be duplicated and routed to the cloud environment to test the infrastructure's resilience under actual load, without impacting the live legacy system. Only after passing the load tests (simulating 1000 users via Locust) will DNS be officially cut over.
- **Resource Scaling Criteria:** 
  - Horizontal Pod Autoscaler (HPA) will trigger when average pod CPU hits 70%.
  - Cluster Autoscaler will add new nodes to the pool if pods are stuck in a `Pending` state due to insufficient resources.

## 4. Resource Tagging Strategy

Tagging is the foundation of cloud governance. Every resource (VMs, databases, load balancers, buckets) must have the following mandatory tags applied via Infrastructure as Code (Terraform/Helm):

| Tag Key | Example Values | Purpose |
| --- | --- | --- |
| `Environment` | `test`, `prod`, `shared` | Cost allocation by environment |
| `Project` | `cloud-cartographer`, `cloud-cartographer` | Identifying which project the resource belongs to |
| `Owner` | `devops-team`, `backend-team` | Tracking ownership for incident response and billing |
| `CostCenter` | `1042`, `2055` | Routing costs to the appropriate financial department |

Any resource discovered without these tags will be flagged by automated compliance checks and scheduled for deletion if not remediated within 48 hours.
