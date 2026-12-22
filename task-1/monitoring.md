# Monitoring plan (design only, thresholds not tested)

## Targets
| Target | Metric (ALB) | Alarm threshold | Window | First actions |
|---|---|---|---|---|
| p95 latency < 800 ms | TargetResponseTime, p95 | > 0.8 s | 2 of 3 periods of 1 min | Check task CPU/memory and count, then DB connections and slow queries. Add tasks only if the app is the bottleneck. |
| 5xx < 1% | 100 * (HTTPCode_ELB_5XX_Count + HTTPCode_Target_5XX_Count) / (RequestCount + HTTPCode_ELB_5XX_Count) | > 1% | 2 of 3 periods of 1 min | See whether ALB or app returns the errors. Check healthy targets, recent release (roll back) and DB failover events. |

The ratio is approximate. p95 is measured at the load balancer, so it excludes the student's network.

## Supporting signals
- ALB HealthyHostCount per AZ
- ECS CPU and memory, running task count
- RDS CPU, connections, replica lag, failover events
- RDS Proxy connection wait time

## Following one request
1. The ALB adds an `X-Amzn-Trace-Id` header.
2. The app writes it in every log line for that request (JSON logs to CloudWatch).
3. Search that ID in ALB access logs and app logs to see status, total time and database time.

Example log line (sample data):
`{"trace_id":"Root=1-abc","route":"POST /applications","status":201,"db_ms":42,"total_ms":95}`

## Protecting student data
- Never log names, emails, phone numbers, student IDs, tokens or request bodies.
- Log route templates, not full URLs with query strings. ALB access logs record full URLs, so never put personal data in URLs.
- Restrict log access and set a 14 day retention.
