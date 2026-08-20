# Voyager Project

🔗 **[GitLab Repository Link](https://gitlab.com/kizma-group/voyager)**
🔗 **[Live Application (Test Environment)](http://test-public.kizma.eu/)**

This repository contains the infrastructure, application code, and CI/CD configuration for the Voyager sample application.

## Project Overview

Voyager is a full-stack application featuring a React frontend, Go fiber backend, and a PostgreSQL database. It allows users to register, log in, and manage their sessions securely. 

The infrastructure is provisioned on Google Cloud Platform (GCP) using Terraform, featuring:
- **Shared Project:** Hosts the Artifact Registry and shared resources.
- **Test & Prod Projects:** Separate environments containing GKE clusters and highly available Cloud SQL instances.
- **GitLab CI/CD:** Automates building, testing, and pushing container images.
- **ArgoCD (App of Apps):** GitOps continuous delivery tool that deploys the application alongside a complete monitoring stack (Prometheus, Loki, Grafana), External-DNS, and External-Secrets.

## Architecture Diagram

```mermaid
graph TD;
    Developer-->|Pushes Code|GitLab_Repo[GitLab Repository];
    GitLab_Repo-->|Triggers|GitLab_CI[GitLab CI Pipeline];
    GitLab_CI-->|Runs Tests & Builds Image|Artifact_Registry[(Artifact Registry)];
    GitLab_CI-->|Updates Manifests|GitLab_Repo;
    
    ArgoCD[ArgoCD in GKE]-->|Polls for Changes|GitLab_Repo;
    ArgoCD-->|Pulls Image|Artifact_Registry;
    ArgoCD-->|Deploys|GKE_Cluster[GKE Cluster];
    
    subgraph GCP [Google Cloud Platform]
      subgraph Shared_Project [Shared Project]
        Artifact_Registry
      end
      
      subgraph Test_Prod_Projects [Test / Prod Environments]
        GKE_Cluster
        Cloud_SQL[(Cloud SQL PostgreSQL)]
      end
    end
    
    GKE_Cluster-->|Connects via Private IP|Cloud_SQL;
```

## Setup Instructions

### 1. Prerequisites
- [Terraform](https://www.terraform.io/downloads.html) installed
- [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) authenticated (`gcloud auth application-default login`)
- GitLab Personal Access Token

### 2. Infrastructure Deployment
Navigate to the terraform directory and deploy the shared resources first, followed by the test and prod environments:
```bash
cd terraform/shared
terraform init && terraform apply

cd ../test
terraform init && terraform apply

cd ../prod
terraform init && terraform apply
```

### 3. CI/CD & Secrets
- Set the `GCP_SERVICE_ACCOUNT_KEY` and `GITLAB_ACCESS_TOKEN` in your GitLab CI/CD variables.
- Deploy the initial External Secrets Operator and ArgoCD manifests in the clusters.

## Usage Guide

### Local Development
To run the application locally using Docker Compose:
```bash
docker compose build
docker compose up -d
```
Access the frontend at `http://localhost:3000`. To clean up, run `docker compose down -v`.

### GitOps Deployments
Any changes pushed to the `main` branch will trigger the CI pipeline to run tests, build the Docker images, and update the tags in the Helm values for the `test` environment. ArgoCD will automatically detect the changes and deploy them.

To deploy to production, manually trigger the `deploy_prod` job in the GitLab CI pipeline.

## Endpoints

| endpoint      | method | body                                           | description       |
| ------------- | ------ | ---------------------------------------------- | ----------------- |
| /api/ping     | GET    |                                                | ping server       |
| /api/session  | GET    |                                                | get user session  |
| /api/login    | POST   | { email String, password String }              | login user        |
| /api/register | POST   | { email String, password String, name String } | register new user |
