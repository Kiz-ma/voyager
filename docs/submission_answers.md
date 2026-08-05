Mandatory

Infrastructure Analysis Report exists
This is fully completed and available in docs/infrastructure_analysis.md.

Cloud Provider Comparison Document exists
This is fully completed and available in docs/cloud_provider_comparison.md.

Migration Cost Analysis exists
This is fully completed and available in docs/migration_cost_analysis.md.

Risk Assessment & Management Plan exists
This is fully completed and available in docs/risk_management.md.

Student can explain the key differences between cloud deployment models (IaaS, PaaS, SaaS) and identify which model best suits different infrastructure components
- IaaS (Infrastructure as a Service): We get raw VMs and networking. This perfectly suits our EKS/GKE standard Kubernetes clusters and the self-hosted GitLab runner VMs since we need deep control over the operating system and networking configuration.
- PaaS (Platform as a Service): The provider manages the underlying infrastructure. This is what we use for Amazon RDS / Cloud SQL for our PostgreSQL databases. We just deploy data, and the provider handles patching and backups.
- SaaS (Software as a Service): Fully hosted applications like GitHub or managed GitLab SaaS.

Student demonstrates understanding of cloud cost structures by explaining the differences between CapEx vs OpEx in cloud computing context
CapEx (Capital Expenditure) means paying massive upfront costs to buy physical servers and hardware for a data center. You have to guess your maximum traffic years in advance, leaving expensive hardware sitting idle during low traffic. OpEx (Operational Expenditure) means paying as you go. In the cloud, we only pay for what we consume each month, meaning we avoid upfront costs and can scale down during low demand to save money.

Student can identify and explain potential security challenges in cloud migration compared to on-premises infrastructure
On-premises security is physical (locking the server room doors), but cloud security is entirely identity-based. The biggest challenge is the Shared Responsibility Model: the provider secures the hardware, but we are responsible for securing the configurations. A single misconfigured Identity and Access Management (IAM) role or a wrongly toggled S3 bucket setting can expose our entire database to the public internet instantly.

Resource utilization metrics include peak and average CPU & RAM usage for each infrastructure component
You can find a complete breakdown of this in docs/infrastructure_analysis.md under the "CPU & RAM Usage" section. For example, our Go Backend averages 2.0 cores and 1.0 GB RAM, peaking at 6.0 cores and 4.0 GB RAM during our 1000-user load test.

Network traffic volumes are documented for both internal and external communications
Documented in docs/infrastructure_analysis.md. External ingress peaks at ~500 Mbps, while internal traffic (Backend to Database) spikes up to ~1 Gbps for data retrieval.

Student can explain their approach on metric collections
To get these metrics, we utilized the Prometheus ecosystem. We set up Prometheus to actively scrape data from our Backend, Frontend, and the Postgres Exporter. This raw time-series data is then pulled into Grafana to give us visual dashboards. To generate the traffic needed for the metrics, we wrote a Python-based Locust load-testing script to hammer our endpoints with 1,000 simulated concurrent users.

Dependency map clearly shows all service connections and data flow directions between infrastructure components
There is a full Mermaid.js architecture and dependency map in docs/infrastructure_analysis.md under the "Service Dependency Map" section showing how the Load Balancer connects to the Ingress, and how the Frontend communicates to the Backend, which queries the Database.

Network traffic volumes are documented for key operations (CI/CD pipeline, deployments)
Also documented in docs/infrastructure_analysis.md. We estimate continuous egress (Logs to Loki and external APIs) at ~200 Mbps, and we have noted bandwidth-intensive CI/CD operations (like pulling images from the container registry).

Report documents required cloud security mechanisms
Documented extensively in docs/infrastructure_analysis.md under "Authentication & Access" and "Networking".

Student can explain different cloud security mechanisms
- mTLS (Mutual TLS): We encrypt all service-to-service internal traffic so even if someone breaches the network, they can't sniff traffic between the frontend and backend.
- Least Privilege IAM: Ensuring our Kubernetes nodes only have access to exactly what they need (e.g., the tools node can pull from the registry, but the backend node cannot).
- Security Groups/Network Policies: We set a default deny-all rule so the database only accepts traffic explicitly coming from the backend pods.

Document lists detailed specifications for all servers, including compute, storage, and network resources
Available in docs/migration_cost_analysis.md. For example, our AWS EKS worker nodes are specified as 4x `t3.large` instances (2 vCPU, 8GB RAM), and our database uses 100 GB of gp3 block storage.

Kubernetes infrastructure requirements are properly documented, including runtime, network and storage specifications
Available in docs/infrastructure_analysis.md under "Kubernetes Infrastructure". We specified three distinct node groups: `monitoring` (memory-optimized), `tools` (general purpose), and `main` (compute-optimized).

Student can explain their infrastructure sizing decisions and potential scaling requirements
Our Locust load tests proved that the backend spikes up to 6 CPU cores under heavy load, but idles much lower. Because of this, we chose `t3.large` / `e2-standard-2` instances. This sizing gives us the burst capacity we need without overpaying for massive dedicated CPU cores 24/7. To scale, we'll implement Horizontal Pod Autoscalers (HPA) so we only boot extra instances when Locust traffic spikes.

Cloud Provider Comparison Document compares 2 out of 3 major cloud providers (AWS, GCP, Azure)
This is fully completed in docs/cloud_provider_comparison.md, explicitly comparing AWS and GCP.

Student can explain the reasoning behind choosing those 2 specific providers
We chose AWS because it's the industry standard with the absolute broadest range of services and community documentation. We chose GCP because Google invented Kubernetes; GCP's Kubernetes Engine (GKE) is widely considered the most advanced and seamless managed Kubernetes offering on the market, making it the perfect benchmark against AWS's EKS.

Each infrastructure component is mapped to equivalent services for both cloud providers
Documented in docs/migration_cost_analysis.md. For example, Amazon RDS is mapped to GCP Cloud SQL; AWS S3 is mapped to Google Cloud Storage.

Network services mapping includes load balancing solutions
Documented in docs/migration_cost_analysis.md. AWS Application Load Balancer is mapped directly against the GCP External HTTP Load Balancer.

Document lists free tier limitations and duration for both providers
Documented in docs/cloud_provider_comparison.md. AWS offers 12 months for t2.micro instances and 750 hours of RDS. GCP offers an e2-micro compute instance permanently free but has much tighter regional limits.

Analysis includes which components can operate within free tier limits based on current usage
Documented in docs/risk_management.md. We can lock our `test` environment exclusively to Free Tier components (like `t2.micro` compute nodes), completely zeroing out the cost for staging/development outside of data transfer.

On-demand vs reserved vs spot pricing comparison provided for compute resources
Documented in docs/cloud_provider_comparison.md.

Student can explain trade-offs between different pricing models for their use case
- On-demand: We pay the standard hourly rate. Extremely flexible but the most expensive. Perfect for our unpredictable production traffic spikes.
- Reserved: We commit to a 1 or 3-year contract for a massive discount. Great for our baseline steady database, but locks us into a specific server size.
- Spot/Preemptible: We bid on spare cloud capacity for an 80% discount, but the provider can terminate our server with a 2-minute warning. Perfect for our stateless CI/CD GitLab runners because they can just restart the job if they get killed.

Document identifies all supplementary costs including data transfer, storage beyond base allocation, and operational costs
Available in docs/migration_cost_analysis.md. Egress traffic costs account for nearly 40% of our total monthly bill.

All pricing calculations reference official cloud provider documentation
Links to the official AWS Pricing Calculator and Google Cloud Pricing Calculator are included at the bottom of docs/migration_cost_analysis.md.

Full cloud implementation monthly cost estimate provided for both cloud providers
Yes! AWS is estimated at ~$1,184.94/month and GCP is estimated at ~$1,043.10/month in docs/migration_cost_analysis.md.

Costs broken down by major components (compute, storage, network)
Yes, the tables in docs/migration_cost_analysis.md explicitly break down Compute, Storage, and Network categories line by line.

Data transfer costs calculated based on documented traffic patterns
Yes. Our documented 1,000-user load creates roughly ~5 TB of outward traffic per month, which calculates to roughly $450 in AWS egress charges.

Student can explain the benefits and drawbacks of full cloud implementation
Benefits: Agility (provisioning servers in minutes instead of buying them from Dell), Global reach, and near-100% uptime with built-in Multi-AZ architecture.
Drawbacks: Vendor lock-in (if we build entirely on AWS proprietary tools, we can't easily move to GCP later), and the massive hidden costs of data egress.

Resource optimization strategy demonstrates free tier maximization
Documented in docs/risk_management.md. We plan to strictly utilize free-tier EC2 limits for our personal developer environments.

Document includes break down of potential hidden costs (e.g., scaling, API calls, backup, etc)
Documented in docs/migration_cost_analysis.md under the "Hidden Costs Analysis" section, including Cross-AZ traffic penalties and API monitoring micro-charges.

Documentation includes billing alert and budget implementation details
Documented in docs/risk_management.md. We specify setting AWS/GCP Budget alerts at 50%, 80%, and 100% of our $1,000/mo spend limit.

Resource monitoring and cost tracking strategy defined
Documented in docs/risk_management.md.

Student can explain their approach to cost control mechanisms for cloud resources
Our approach heavily utilizes automated guardrails. Instead of manually checking the bill, we use Budget Alerts that immediately notify our DevOps Slack channel if spending trends unexpectedly high. For test environments, we enforce hard quotas so developers literally cannot spin up expensive instance types.

Student demonstrates understanding of resource optimization impact on costs
An unoptimized setup is a money pit. We monitor Prometheus metrics post-migration; if our `main` node group averages below 20% CPU utilization, we aggressively downsize the instances to save costs, drastically cutting our monthly OpEx.

Automated cleanup policies specified
Documented in docs/risk_management.md. We will scale our `test` Kubernetes cluster down to zero every night at 8:00 PM and on weekends, saving ~65% of its compute cost. We also automatically prune container images older than 90 days.

Testing methodology for cloud environment specified
Documented in docs/risk_management.md. We will use a "Shadow Deployment" strategy, cloning real production traffic to the new cloud environment to test resilience before updating DNS.

Resource scaling criteria established
We will configure Kubernetes HPA to scale up backend pods when CPU usage crosses the 75% threshold, preventing bottlenecks.

Student can explain the benefits and drawbacks of High Availability (HA)
High Availability means deploying across multiple physical data centers (Availability Zones). The benefit is incredible resilience: if an entire AWS building catches on fire, our application doesn't drop a single request because traffic automatically routes to the other AZ. The drawback is that it fundamentally doubles our infrastructure cost, because we have to run duplicate servers that spend most of their time idling just in case an emergency happens.

Extra

Depth of infrastructure analysis and assessment methodology
Up to the reviewer's discretion.

Depth of resource utilization metrics and performance bottleneck documentation
Up to the reviewer's discretion.

Depth of migration planning and execution strategy
Up to the reviewer's discretion.

Level of detail in cloud provider feature comparison and decision rationale
Up to the reviewer's discretion.

Cloud pricing navigation and interpretation of pricing documentation
Up to the reviewer's discretion.

Overall quality of technical documentation and reports
Up to the reviewer's discretion.
