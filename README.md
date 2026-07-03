# ft_iac — IaC-1 (42 cursus)

Cloud infrastructure (AWS, Terraform, HCP Terraform) deploying the NestJS web
app under `web-app/`.

## Layout

```
ft_iac/
├── web-app/      ← provided NestJS app (only modified to display the serving instance)
├── infra/        ← Terraform — start here
│   ├── main.tf       ← mandatory + always-on bonuses
│   ├── bonus.tf      ← optional bonuses (HTTPS, multi-region)
│   └── modules/
│       ├── mandatory/    network, secrets, database, alb, compute, monitoring
│       └── bonus/        logging, backup, chaos, dns, geo
├── scripts/      ← deploy + test helpers (HA test, load test, artifact upload)
└── .github/      ← CI: terraform plan on PR, apply on main (via HCP Terraform)
```

## Quick start

1. Set up HCP Terraform — see `infra/README.md`.
2. From `infra/`: copy `terraform.tfvars.example` → `terraform.tfvars`, edit `alert_email`, then `terraform init && terraform apply`.
3. Run `scripts/upload-artifact.sh` to push the built app to the S3 bucket created by Terraform.
4. Open the `app_url` Terraform printed.

## Subject

See `en.subject.pdf`.
