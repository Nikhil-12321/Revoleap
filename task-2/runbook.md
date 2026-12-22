# Runbook: delayed delivery notifications

## 1. Impact and analysis
| UTC | Backlog growth (in - sent) | Oldest message (target < 120 s) |
|---|---|---|
| 14:05 | 32/s | 146 s |
| 14:15 | 13/s | 410 s |
| 14:20 | 14/s | 530 s |

Rough backlog at 14:20: about 27,000 (assumes linear change between samples). DLQ: 61.

**Observed:** concurrency 20 to 100, partner 429s, repeated attempts, handler re-sends a copy and returns success.
**Hypothesis:** concurrency above the 50/s limit plus immediate re-send causes a retry loop.

**Checks that could disprove it**
1. Partner shows an outage or a limit below 50/s that started before the rollout.
2. Logs show few repeats per notification. Logs Insights (field names assumed):
   `filter status = 429 | stats count(*) as attempts by notification_id | sort attempts desc | limit 20`

## 2. First 15 minutes
1. Page the service owner; contact the partner. Tell the incident lead.
2. With incident lead approval, set the SQS event source maximum concurrency to 45. Undo: restore the old value.
3. Do not purge the queue or replay the DLQ.
4. Check 429/s, Sent/s and oldest age every 5 minutes.

20 workers would not drain the queue: about 20/s out against 35/s in. At 45, about 10/s spare, so roughly 45 minutes to drain if calls succeed.

## 3. Safe retries and DLQ
- On 429, stop sending copies. Return the record in `batchItemFailures`, with exponential backoff and jitter through visibility timeout.
- Set a redrive policy (for example maxReceiveCount 5).
- Prevent duplicates with a conditional write on notification ID; send it to the partner as an idempotency key if supported (assumption).
- Before replay: sample DLQ messages without deleting, group by error, fix the cause, check which were already sent, then replay at a low rate.

## Dashboard and alerts
**Dashboard:** In/s, Sent/s, oldest age, visible messages, 429/s, DLQ depth, Lambda concurrency.

| Alert | Rule | Action |
|---|---|---|
| Queue delay | oldest age > 120 s for 3 min | page on-call, follow this runbook |
| DLQ growth | DLQ depth increases in 5 min | inspect errors, do not replay |

**Recovered when:** oldest age < 120 s for 15 min, backlog near normal, 429 near 0, DLQ not growing.
