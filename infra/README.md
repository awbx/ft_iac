# Infrastructure

Two EC2 servers running the NestJS app, a load balancer in front, MySQL behind,
alarms when things break — plus a handful of bonus features (logs, dashboard,
backups, chaos test, optional HTTPS, optional multi-region).

```
infra/
├── main.tf              ← primary region: mandatory + always-on bonuses
├── bonus.tf             ← conditional bonuses (HTTPS + multi-region)
├── variables.tf         ← knobs you can tweak
├── locals.tf            ← friendly-name maps + bonus feature flags
├── providers.tf         ← AWS provider (primary) + alias (secondary)
├── versions.tf          ← Terraform + AWS provider pins
├── backend.tf           ← state lives in HCP Terraform
├── outputs.tf           ← values printed after apply
├── terraform.tfvars.example
└── modules/
    ├── mandatory/
    │   ├── network/         ← VPC, subnets across 2 AZs, security groups
    │   ├── secrets/         ← random DB password + session secret in Secrets Manager
    │   ├── database/        ← RDS MySQL
    │   ├── alb/             ← Application Load Balancer + target group
    │   ├── compute/         ← Auto Scaling Group of EC2s + S3 artifact bucket
    │   └── monitoring/      ← SNS topic + 5 CloudWatch alarms + dashboard
    └── bonus/
        ├── logging/         ← CloudWatch log groups (always-on)
        ├── backup/          ← AWS Backup vault + daily plan (always-on)
        ├── chaos/           ← AWS FIS template that kills a random EC2 (always-on)
        ├── dns/             ← ACM cert + Route53 alias (HTTPS toggle)
        └── geo/             ← Route53 latency routing (multi-region toggle)
```

## How to read it

`main.tf` is the entry point — read top-to-bottom. Each `module` block calls a
matching directory under `modules/`, and the outputs of one module become the
inputs of the next.

`bonus.tf` is only relevant when you turn on `domain_name` or `secondary_region`
in `terraform.tfvars`. Otherwise its `count = … ? 1 : 0` blocks all evaluate to
zero and create nothing.

Each module has the same three (or four) files: `main.tf`, `variables.tf`,
`outputs.tf`, `versions.tf`.

## How to deploy

### 1. Set up HCP Terraform once

1. Create a free HCP Terraform account.
2. Create an org, then a workspace named `ft-iac` (CLI-driven workflow).
3. In `infra/backend.tf` replace `REPLACE-ME` with your org slug.
4. In the workspace, set environment variables:
   - `AWS_ACCESS_KEY_ID` (sensitive)
   - `AWS_SECRET_ACCESS_KEY` (sensitive)
   - `AWS_DEFAULT_REGION` = `eu-west-3` (or whichever)
5. From your laptop: `terraform login`.

### 2. Apply

```sh
cd infra
cp terraform.tfvars.example terraform.tfvars   # then edit alert_email
terraform init
terraform apply
```

### 3. Upload the app artifact

```sh
../scripts/upload-artifact.sh
```

(Run again per region if you turn on multi-region.)

### 4. Confirm the SNS subscription email

CloudWatch alarms publish to SNS, which emails `alert_email`. AWS sends a
"confirm your subscription" email on the first apply — click the link.

## Bonus toggles

Everything below is opt-in. Set the variable, `terraform apply`, done.

### HTTPS

You need a domain you control and a Route53 hosted zone for it.

```hcl
# in terraform.tfvars
domain_name    = "todo.example.com"
hosted_zone_id = "Z1234567890ABC"
```

Apply provisions an ACM cert (DNS-validated), an A-record alias to the ALB,
and an HTTPS listener on port 443. The HTTP listener on 80 is unchanged.

### Multi-region

```hcl
# in terraform.tfvars
secondary_region = "US"
```

Apply duplicates network + alb + compute + monitoring + logging in the second
region. The database stays in the primary region — secondary EC2s connect
cross-region. Doubles compute + ALB + monitoring cost.

### Multi-region + HTTPS together

Set all three (`domain_name`, `hosted_zone_id`, `secondary_region`) and Route53
latency routing kicks in: users get sent to the closest region automatically,
with health-checked failover via the ALBs.

### Always-on bonuses (no toggle needed)

- **Logs** — Logs Insights → log group `/ft-iac/app`.
- **Dashboard** — open `dashboard_url` from the output.
- **Backup** — first snapshot at 03:00 UTC tomorrow; visible in AWS Backup → `ft-iac-vault`.
- **Chaos** — `aws fis start-experiment --experiment-template-id $(terraform output -raw chaos_experiment_id)`.

## Teardown

```sh
terraform destroy
```

## Knobs

| Variable | Default | Meaning |
|---|---|---|
| `region` | `EU` | Friendly region. Map in `locals.tf`. |
| `size` | `small` | EC2/RDS preset. Map in `locals.tf`. |
| `alert_email` | (required) | Where alarms go. |
| `asg_min` / `asg_max` / `asg_desired` | 2 / 4 / 2 | ASG bounds. |
| `domain_name` | `null` | Bonus: enables HTTPS. |
| `hosted_zone_id` | `null` | Bonus: required with `domain_name`. |
| `secondary_region` | `null` | Bonus: enables multi-region. |
