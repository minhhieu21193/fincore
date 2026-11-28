output "repository_arns" {
  description = "Repository ARNs by short name."
  value       = { for k, r in aws_ecr_repository.this : k => r.arn }
}

output "registry" {
  description = "Registry host (<account>.dkr.ecr.<region>.amazonaws.com)."
  # Every repository is in the same registry; take the host from the first.
  value = split("/", values(aws_ecr_repository.this)[0].repository_url)[0]
}
