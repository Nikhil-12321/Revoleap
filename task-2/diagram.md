# Flow (unverified paths marked as assumptions)

```mermaid
flowchart LR
  Q[SQS queue] --> L[Lambda]
  L -->|send| P[Partner API, limit 50/s]
  P -->|429| L
  L -->|CURRENT: new copy at once, returns success| Q
  L -.->|PROPOSED: batch item failure with backoff| Q
  Q -.->|"PROPOSED: after 5 receives (assumption)"| D[DLQ]
  Q -.->|oldest age| CW["CloudWatch alarms (assumption)"]
  D -.->|depth| CW
  CW -.->|page| E[On-call engineer]
```
