# Deployment architecture (design only, not deployed)

```mermaid
flowchart TB
  U[Student] -->|DNS lookup| R53[Route 53]
  U -->|HTTPS 443| ALB
  subgraph VPC["VPC 10.0.0.0/16"]
    subgraph PUB["Public subnets: AZ-a, AZ-b"]
      ALB[Application Load Balancer]
      NAT[NAT gateway, one per AZ]
    end
    subgraph APP["Private app subnets: AZ-a, AZ-b"]
      ECS[ECS Fargate tasks]
    end
    subgraph DATA["Private DB subnets: AZ-a, AZ-b, AZ-c"]
      PX[RDS Proxy]
      DB[(RDS PostgreSQL: 1 writer, 2 readers)]
    end
  end
  ALB -->|TCP 8080| ECS
  ECS -->|TCP 5432| PX
  PX -->|TCP 5432| DB
```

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
