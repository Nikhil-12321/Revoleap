# CI/CD flow (untested design)

```mermaid
flowchart TD
  C[Commit to main] --> T{Tests pass?}
  T -->|no| X[Stop]
  T -->|yes| B[Build once, push to ECR, record digest]
  B --> S[Deploy to staging]
  S --> SH{Healthy?}
  SH -->|no| SR[Roll back staging and stop]
  SH -->|yes| AP[Manual approval]
  AP --> P[Deploy same digest to production]
  P --> PH{Healthy?}
  PH -->|yes| OK[Release complete]
  PH -->|no| RB[Redeploy previous task definition]
  RB --> V[Wait until stable, mark pipeline failed]
```

## Notes
- The image is built once and promoted by digest, so staging and production run the same bytes.
- Manual approval needs a required reviewer on the production environment.
- Database changes must be backward compatible, because rollback restores only the application.
- Assumes a Dockerfile at repo root, a /health endpoint and existing ECS services.
- Untested: the workflow and deploy.sh have never run.
