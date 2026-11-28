# AWS demo day, second run: 2026-11-29 (ap-southeast-1, small-team profile)

Re-run of items a), b), e), f) of [`docs/aws-demo-day.md`](../../../aws-demo-day.md)
after PR #7 (the CDE key lets EC2 decrypt node volumes at launch), plus c)
with the fixed denial query. First run: [`../README.md`](../README.md).
Account ID, domain, zone and instance IDs, email and IP addresses are redacted.

## Result

| Item | Result | Evidence |
|---|---|---|
| e) node root volumes | **PASS** | CDE node on-demand (`lifecycle` null), root volume on the CDE key; Spot node (`lifecycle: spot`) and system nodes on the platform key. No failed launch. CloudTrail: `kms:Decrypt` by `assumed-role/aws:ec2-infrastructure/<instance>`, `sessionIssuer.arn` = `arn:aws:iam::<account>:role/aws:ec2-infrastructure`, context `aws:ebs:id`, no errorCode, on both keys. [`e-node-volumes.txt`](e-node-volumes.txt) |
| a) payment end to end | **PASS** | `status: captured`; notifier `webhook delivered` for the payment, sink `POST /webhooks` 204. CloudTrail: `GenerateDataKey` by `fincore-demo-payments-api-…` and `Decrypt` by `fincore-demo-notifier-…`, both via `sqs.amazonaws.com`, `aws:sqs:arn` = payment-events queue, no errorCode. [`a-payment.txt`](a-payment.txt) |
| b) poison message to the DLQ | **PASS** | five `malformed event; leaving for DLQ` lines 30 s apart; DLQ 1 message, main queue 0. `ApproximateReceiveCount` 6 = the notifier's 5 + the admin's receive in step 3. **Open question answered:** no principal generated a data key for the DLQ (no KMS event with the DLQ's `aws:sqs:arn` at all); SQS moves the ciphertext unchanged, and the admin's read from the DLQ decrypted with the *source* queue's context. Recorded in `compliance-mapping.md`. [`b-dlq.txt`](b-dlq.txt) |
| f) Velero restore without CDE Secrets | **PASS** | newest CDE backup: 67 items, no `v1/Secret`. Namespace deleted at T0 = 21:16:04; ExternalSecrets Ready at T1 = 21:17:16 (**72 s**); first payment at T2 = 21:25:21: **RTO 9 min 17 s** (kind, whole cluster: 18 min 14 s). Each Secret owned by its ExternalSecret, created 21:17:13 (after T0). [`f-velero-restore.txt`](f-velero-restore.txt) |
| c) Aurora, PI, RDS logs (re-run) | **PASS** | storage, PI and the log group on the CDE key; 438 log lines; PI top SQL `CREATE DATABASE payments OWNER payments`; fixed denial query (every KMS event name, time window, key ID in resources or message) returns nothing. [`c-aurora-pi-logs.txt`](c-aurora-pi-logs.txt) |
| g) `down.sh` | **PASS after fixes** | 3 attempts (below); direct checks find nothing billable. [`g-after-down-direct-checks.txt`](g-after-down-direct-checks.txt) |

## Found and fixed on the day

- **Velero had no AWS credentials** (backup location `Unavailable`, `no EC2 IMDS role found`): the Pod Identity association named `velero`, the chart's server runs as `velero-server`. `modules/eks` now uses `velero-server`; applied with `-target`, Velero restarted, then a CDE backup was taken from the schedule. The first scheduled backups (before the fix) had `FailedValidation`.
- **`down.sh` timed out on Karpenter nodes:** the ledger, payments-api and notifier PDBs allow 0 disruptions once no NodePool is left. Step 3 now deletes those PDBs first.
- **`terraform destroy` stopped on `BucketNotEmpty`** for the backups and CloudTrail buckets (versioned, no `force_destroy`). Step 5 now empties both first, and deletes the `RDSOSMetrics` log group that RDS creates itself.

Not fixed (logged in `docs/decisions-log.md`): `payments-api` shows OutOfSync because Argo Rollouts edits the canary/stable Service selectors (app Healthy); the restore reports `PartiallyFailed` for backed-up Pods and stale TargetGroupBindings, which the ReplicaSets and the Ingress recreate.

## Timeline (UTC, 2026-11-28)

| Time | Event |
|---|---|
| 20:38:11 | safety net armed (fires 02:08 UTC), `up.sh` started |
| about 20:55–21:01 | apply complete (214 resources); release workflow pushed and signed the images |
| 21:02:42 | first CDE node Ready |
| 21:08–21:28 | items e), a), b), f), c) |
| 21:29 | `down.sh` #1: timed out on Karpenter nodes (PDBs) |
| 21:46 | `down.sh` #2: everything destroyed but two non-empty buckets |
| 22:01 | buckets emptied, `down.sh` #3: `Destroy complete! Resources: 2 destroyed.` |
| 22:02 | `RDSOSMetrics`, the sub-zone and its NS record deleted; safety net cancelled |

Up about **3 h 24 min** (cap 5 h). Estimated cost **about $4–5** (small-team
rate $1.32/h from `docs/cost.md`, fewer nodes than it assumes).

## After teardown

Only the two Terraform state buckets and their KMS keys remain, plus the parent
hosted zone and the domain (the owner's). Nine KMS keys are `PendingDeletion`
(not billed). `down.sh`'s own leftover check still listed EC2 Fleet and other
ARNs from the tagging API, which keeps tags of deleted resources for a while;
every billable type was checked directly.
