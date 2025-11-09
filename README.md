# Cloudflare to Microsoft Sentinel Secure Function App

This repository contains a secure implementation of an Azure Function App that ingests Cloudflare DNS logs into Microsoft Sentinel. The solution is an enhanced version of the original Cloudflare Function App preview connector, addressing several security considerations and limitations present in the initial implementation.

## Solution Overview

The solution consists of two main components:

### Infrastructure as Code (./iac)

The `iac` directory contains Terraform configurations for deploying all required Azure resources:

- Azure Function App with consumption plan
- Application Insights for monitoring
- Virtual Network integration
- Storage accounts
- RBAC assignments
- Data Collection Rules and custom table

Key security improvements in the infrastructure:

- Managed Identity authentication instead of connection strings
- Virtual Network integration for enhanced network security
- Modern Azure Monitor ingestion endpoints (DCR) instead of legacy HTTP Data Collector API
- Proper RBAC assignments following the principle of least privilege

### Function App Code (./code)

The `code` directory contains the Python-based Azure Function implementation that processes and ingests Cloudflare DNS logs into Microsoft Sentinel.

## Architecture

- Azure Function App (Consumption Plan)
  - Python 3.12 runtime
  - Virtual Network integration
  - Managed Identity enabled
- Azure Monitor
  - Data Collection Rules
  - Custom table
- Azure Storage
  - Blob storage for Cloudflare logs
  - Function app storage

```mermaid
graph TB
    subgraph "Resource Group"
        subgraph "Virtual Network"
            subgraph "App Subnet"
                FA[Function App<br>Python 3.12]
            end
        end
        AI[Application Insights]
        SA[Storage Account<br>PDNS container]
        DCR[Data Collection Rule]
    end
    
    subgraph "Log Analytics Workspace"
        LAW[Azure Sentinel<br>Cloudflare_CL custom table]
    end
    
    SA -->|Read Logs| FA
    FA -->|Send Logs| DCR
    DCR -->|Ingest| LAW
    FA -->|Telemetry| AI
```

## Security Improvements

This implementation addresses several security considerations that were present in the original preview connector:

### 1. Storage Account Authentication
- **Original**: Used connection strings for storage account access
- **Improved**: Implements Managed Identity authentication with specific RBAC assignments

### 2. Sentinel Workspace Authentication
- **Original**: Relied on shared keys for workspace authentication
- **Improved**: Uses Entra ID authentication through Managed Identity

### 3. Data Ingestion Method
- **Original**: Used deprecated HTTP Data Collector API
- **Improved**: Implements modern Log Ingestion API with Data Collection Rules (DCR)

## References:
- [Cloudflare integration with Sentinel](https://developers.cloudflare.com/analytics/analytics-integrations/sentinel/)
- [Data collector API deprecated](https://techcommunity.microsoft.com/blog/microsoftsentinelblog/transitioning-from-the-http-data-collector-api-to-the-log-ingestion-api%E2%80%A6what-doe/4403568)
- [Advantages of the Log Ingestion API](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/custom-logs-migrate#advantages-of-the-log-ingestion-api)
- 