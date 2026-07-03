# GitHub Actions — Terraform CI

Two workflows that run via HCP Terraform: plan on PRs, apply on `main`.

| Workflow | Trigger | What it does |
|---|---|---|
| `terraform-plan.yml` | `pull_request` touching `infra/**` | Sends the config to HCP for a speculative plan; comments the summary on the PR |
| `terraform-apply.yml` | `push` to `main` (or manual `workflow_dispatch`) | Sends the config to HCP and applies, gated by the `production` environment approval |

## Setup

1. **HCP Terraform team API token** (Org Settings → API Tokens).
2. **Repo secrets / vars** (Settings → Secrets and variables → Actions):
   - `TF_API_TOKEN` (secret) — the team token
   - `TF_CLOUD_ORGANIZATION` (variable) — your HCP org slug
3. **Workspace `ft-iac`** in HCP must already exist (CLI-driven workflow). AWS credentials live in the workspace's Variables tab.
4. **Branch protection on `main`** — require the `Terraform Plan` check before merge.
5. **Environment `production`** — Settings → Environments → require reviewers. Apply pauses for human approval.
