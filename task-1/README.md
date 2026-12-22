# Task 1: Placement portal on AWS (design only, not deployed)

| Deliverable | File |
|---|---|
| Deployment architecture | architecture.md |
| Pipeline and CI/CD flow | pipeline.yml, deploy.sh, cicd.md |
| SQL | schema.sql |
| Monitoring plan | monitoring.md |

## Assumptions
- Region ap-south-1; times are IST; the API listens on port 8080 and has a /health endpoint.
- One task handles about 50 req/s (not load tested).
- pipeline.yml is kept here for review. To run it, it must be in .github/workflows/.

## AI use
I used an AI assistant to draft these files. I checked that the diagrams render on GitHub and reviewed the file structure. The pipeline, script, SQL and thresholds are untested.
