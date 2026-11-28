# AWS demo day: 2026-11-28 (ap-southeast-1, small-team profile)

First real run of [`docs/aws-demo-day.md`](../../aws-demo-day.md). Account ID,
domain, hosted zone IDs, instance IDs, email and IP addresses are redacted.

## Result

| Item | Result | Why |
|---|---|---|
| a) payment end to end | **SKIPPED** | payments-api, ledger and notifier were never deployed: no CDE node could start (item e), so the CDE `db-init` hook timed out and the root app stopped at wave 5 |
| b) poison message to the DLQ | **SKIPPED** | notifier not deployed (same cause); the DLQ principal question stays open in `compliance-mapping.md` |
| c) Aurora, PI, RDS log group under `OnlyThroughServices` | **PASS** (partial) | storage, Performance Insights and the log group all use the CDE key; the log group received 432 lines; PI answers but has no SQL, because no service ever connected. The denial query returned nothing, **but** it looks up by `ResourceName` and missed item e's denials, whose events carry no `resources` |
| d) admin with `kms:*` cannot use the CDE key | **PASS** | Encrypt and GenerateDataKey: `AccessDeniedException ... explicit deny in a resource-based policy`; Decrypt of an invalid blob: `InvalidCiphertextException` (KMS parses before it authorises); Secrets Manager still shows the CDE secret |
| e) node root volumes on the right keys | **FAILED** | 22 CDE launches (c6g.large, on-demand) all ended `Client.InternalError: Client error on launch`. CloudTrail: `kms:Decrypt` on the CDE key by `assumed-role/aws:ec2-infrastructure/<instance>` denied "with an explicit deny in a resource-based policy", i.e. the `OnlyThroughServices` statement. System nodes: root volumes encrypted with the platform key (correct). No Spot node: no general workload was ever scheduled |
| f) Velero restore without CDE Secrets | **SKIPPED** | the CDE workloads never ran; the restore and RTO need item e fixed first |
| g) `down.sh` leaves nothing billable | **PASS after fixes** | three attempts (below); the script never printed "nothing billable left" because the tagging API still listed deleted resources, but direct checks of every billable type found nothing |

Not fixed on the day, by the owner's instruction (items longer than 20
minutes are skipped, not fixed): the item e key policy. Next step: let
`aws:ec2-infrastructure` decrypt for EBS at launch (it calls without
`kms:ViaService`), extend the kms test, and re-run a), b), e), f).

## Timeline (UTC)

| Time | Event |
|---|---|
| 11:26 | `up.sh` #1: state bucket, then plan failed (`modules/ecr` output used `one()` on four repositories) |
| 11:31 | `up.sh` #2: 211 resources, then `LimitExceeded: PolicySize 6144` on the Karpenter controller policy |
| 11:33 | release workflow #1: OIDC denied (immutable subject) |
| 11:49 | `up.sh` #3: inline Karpenter policy, OIDC `sub_prefix`; apply complete |
| 11:51 | release workflow #2: 4 images built, scanned, signed, pushed; tags bumped on main |
| 12:2x | Argo CD stuck: `kube-prometheus-stack` (wave -10) needs `gp3-encrypted` from `storage` (wave -5); fixed (wave -11), `up.sh` #4 with `gitops_revision` = this branch |
| 13:0x | `up.sh` #4: "applications not healthy after 45 minutes" (root app waiting on `cde-base`) |
| 19:10 | session back after a network outage; safety-net `down.sh` armed for 04:30 local (`down-autorun.log`) |
| 19:16–19:18 | items c, d, e |
| 19:19 | `down.sh` #1: timed out deleting PVCs (pods and the Prometheus operator still held them) |
| 19:47 | `down.sh` #2: destroyed everything except the CloudTrail bucket (`BucketNotEmpty`) |
| 19:48 | bucket emptied (430 versions); `down.sh` #3: `Destroy complete! Resources: 1 destroyed.` |
| 19:49 | two log groups created by services deleted by hand (`RDSOSMetrics`, an orderflow Container Insights group); the hand-made `fincore.<domain>` zone and its NS record deleted |

Billable resources existed from about 11:32 to 19:48 UTC: **about 8 h 15 min**,
past the 8 h cap (the session lost network access in between). At the
small-team rate of $1.32/h (docs/cost.md, which assumes 8 nodes; this run had
2) the estimate is **$9–11**.

## After teardown

`g-after-down-direct-checks.txt`: no instance, volume, ENI, NAT gateway,
endpoint, VPC, load balancer, EKS cluster, Aurora cluster, queue, secret, ECR
repository, WAF ACL or backup vault left. Left on purpose: the state bucket and
its KMS key. Four KMS keys are `PendingDeletion` (not billed). Cost Explorer for
the following day still has to be checked by the owner.

## Files

- `c-aurora-pi-logs.txt`, `d-admin-cde-key.txt`, `e-node-volumes.txt`: CLI output per item.
- `g-down-attempt1.log` … `g-down-attempt3.log`, `g-after-down-direct-checks.txt`: teardown.
- `down-autorun.log`: the safety net, armed and then cancelled.

No screenshots: the payment, Performance Insights console and Cost Explorer
views that the checklist asks for were not reachable (a), b) skipped; no
console session).
