# Deployment architecture (design only, not deployed)

```mermaid
flowchart TB
  U[Student] -->|DNS lookup| R53[Route 53]
  U -->|HTTPS 443| ALB
  subgraph VPC["VPC 10.0.0.0/16"]
    ALB["ALB (public subnets in AZ-a and AZ-b)"]
    subgraph A["AZ-a"]
      NA["Public subnet: NAT gateway A"]
      EA["Private app subnet: ECS tasks"]
      W[("Private DB subnet: writer")]
    end
    subgraph B["AZ-b"]
      NB["Public subnet: NAT gateway B"]
      EB["Private app subnet: ECS tasks"]
      R1[("Private DB subnet: reader 1")]
    end
    PX["RDS Proxy (private DB subnets)"]
    R2[("AZ-c private DB subnet: reader 2")]
  end
  ALB -->|TCP 8080| EA
  ALB -->|TCP 8080| EB
  EA -->|TCP 5432| PX
  EB -->|TCP 5432| PX
  PX -->|TCP 5432| W
  W -.->|replication| R1
  W -.->|replication| R2
  EA -.->|outbound| NA
  EB -.->|outbound| NB
```
## Scaling
Assumption (not load tested): one task (1 vCPU, 2 GB) handles 50 req/s.
- Normal: 2 tasks, one per AZ.
- 08:40 IST: scheduled scaling sets minimum to 10 tasks. If one AZ fails, the remaining 5 give about 250 req/s.
- Target tracking on ALB request count per target, maximum 16 tasks.
- 09:45 IST: minimum returns to 2.

## IAM
- Task execution role: pull image from ECR, write logs, read required secrets.
- Task role: only the permissions the application itself needs.
- Deploy role: GitHub Actions assumes it through OIDC, so no stored AWS keys.

## Cost trade-off
A Multi-AZ DB cluster (writer + 2 readers) costs more than a Multi-AZ instance deployment. I chose it for shorter failover. The failover error rate is not yet measured.

## Routes
| Subnet | Route |
|---|---|
| Public | 10.0.0.0/16 local, 0.0.0.0/0 to Internet Gateway |
| Private app | local, 0.0.0.0/0 to NAT in same AZ |
| Private DB | local only |

## Security groups
| Target | Port | Allowed source |
|---|---|---|
| ALB | 443 | 0.0.0.0/0 |
| ECS tasks | 8080 | ALB security group |
| RDS Proxy | 5432 | ECS security group |
| RDS | 5432 | Proxy security group |
