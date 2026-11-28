# Upwork portfolio entry

**Title** (62 characters)

Production-grade payments on AWS EKS: GitOps, canary, PCI zone

**Description** (576 characters)

Payment platform built the way a regulated fintech runs one: a double-entry ledger enforced by the database, an isolated cardholder-data zone (signed images, default-deny network, its own KMS key), and canary releases that roll back on SLO metrics. GitOps with Argo CD; Terraform for EKS, Aurora and SQS. Ran on AWS on 28-29 Nov 2026 (small-team profile, one demo run, no production traffic): a payment end to end through KMS-encrypted SQS, and the CDE namespace restored from Velero in 9 min 17 s. The first real apply found bugs static checks missed; each fix is documented.

**Skills** (5)

- Kubernetes (Amazon EKS)
- Terraform
- GitOps (Argo CD, Argo Rollouts)
- Site Reliability Engineering
- Cloud Security (PCI DSS)

**Thumbnail**

`docs/img/architecture-cde.png`: the cardholder-data zone and every allowed flow; the dark zone boundary reads well at thumbnail size.

**Images**, in this order after the thumbnail. Each is rendered from a redacted evidence file, lines unedited, with the file and line numbers in its caption:

1. `docs/img/aws-payment-cloudtrail.png`: "A real payment on AWS: captured, webhook delivered, and CloudTrail shows the queue's data key used only by payments-api and the notifier, through SQS."
2. `docs/img/aws-node-volumes.png`: "Cardholder-data nodes boot on the zone's own KMS key, general Spot nodes on the platform key."
3. `docs/img/aws-velero-restore.png`: "The cardholder-data namespace deleted and restored from a backup with no Secrets in it: first payment again after 9 min 17 s."

**Sources for every claim**

- AWS runs: `docs/evidence/aws/rerun/README.md` (items a, b, c, e, f: 2026-11-28/29 UTC, small-team profile) and `docs/evidence/aws/README.md` (first run)
- What broke and how it was fixed: README "What broke on the first real apply", `docs/decisions-log.md`
- Canary rollback, chaos, kind DR: `docs/phase-1-results.md`, `docs/phase-3-results.md`

**Links**

- Repository: https://github.com/minhhieu21193/fincore
