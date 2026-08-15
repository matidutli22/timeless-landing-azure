# Timeless Landing — Azure Static Web App (IaC + CI/CD)

Production-grade deployment of a static marketing site to **Azure Static Web Apps**,
provisioned with **Infrastructure as Code** (Bicep *and* Terraform) and shipped by a
**GitHub Actions** pipeline that authenticates with **OIDC — no stored secrets**.

> This repository is a DevOps portfolio piece. The application itself is a small
> static landing page; the point is *how* it is built, deployed, and operated.

---

## Architecture

```mermaid
flowchart LR
    dev[Developer] -->|git push / PR| gh[GitHub repo]
    gh -->|GitHub Actions + OIDC| az[(Azure)]
    subgraph az [Azure subscription]
      rg[Resource Group]
      swa[Static Web App - Free]
      ai[Application Insights]
      law[Log Analytics]
      rg --- swa
      rg --- ai
      rg --- law
      ai --> law
    end
    swa -->|serves| users[Visitors]
    ai -->|availability test| swa
```

**Flow:** a push to `main` triggers the pipeline → it logs in to Azure with a
short-lived OIDC token → runs `what-if` to preview infra changes → deploys the
Bicep template → uploads the site content to the Static Web App. Pull requests get
their own disposable preview URL, torn down on merge/close.

---

## Repository layout

```
.
├── src/                      # the static site (deployed as-is, no build step)
│   ├── index.html
│   ├── 404.html
│   └── staticwebapp.config.json   # routes, security headers, 404 fallback
├── infra/
│   ├── bicep/                # primary IaC (Azure-native)
│   │   ├── main.bicep
│   │   ├── main.bicepparam
│   │   └── modules/          # monitoring, staticSite, availability
│   └── terraform/            # equivalent IaC in Terraform (alternative)
├── .github/workflows/
│   ├── deploy.yml            # main → validate, deploy infra, deploy app
│   └── pr-preview.yml        # PR → what-if + preview environment
├── scripts/
│   └── bootstrap-oidc.ps1    # one-time: create OIDC federated identity
└── docs/
    └── CONCEPTS.md           # learning guide: every concept, EN + ES
```

---

## Prerequisites

- An **Azure subscription** (the free trial includes credit; this stack fits the
  free tier for hosting).
- **Azure CLI** (`az`) and, for the Terraform path, **Terraform** ≥ 1.6.
- A **GitHub repository** for this code.

---

## Setup (once)

1. `az login`
2. Run the OIDC bootstrap (PowerShell):
   ```powershell
   ./scripts/bootstrap-oidc.ps1 -GitHubOrg "<org>" -GitHubRepo "<repo>" -SubscriptionId "<sub-id>"
   ```
3. In GitHub → **Settings → Secrets and variables → Actions → Variables**, add the
   three values the script prints: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
   `AZURE_SUBSCRIPTION_ID`. (They are identifiers, not secrets.)

## Deploy

- **Automatic:** push to `main`. The `Deploy (main)` workflow does the rest.
- **Manual (Bicep):**
  ```bash
  az group create -n rg-timeless-landing-prod -l westeurope
  az deployment group create -g rg-timeless-landing-prod \
    -f infra/bicep/main.bicep -p infra/bicep/main.bicepparam
  ```
- **Manual (Terraform):**
  ```bash
  cd infra/terraform
  terraform init && terraform apply
  ```

> ⚠️ Bicep and Terraform describe the **same** resources. Run **one** of them, not
> both against the same names — two IaC tools managing one resource fight over state.

---

## Design decisions

| Decision | Why |
|---|---|
| **Azure Static Web Apps (Free)** | Purpose-built for static sites: global CDN, free managed SSL, preview environments, GitHub-native deploy. $0 for this workload. |
| **OIDC federated identity** | No long-lived client secret to store, rotate, or leak. GitHub gets a short-lived token per run. |
| **Bicep + Terraform** | Bicep = Azure-native, concise. Terraform = multi-cloud, ubiquitous in job postings. Both included to demonstrate range. |
| **`what-if` / `plan` on PRs** | Review infra changes *before* they apply — the IaC equivalent of a code diff. |
| **Workspace-based App Insights** | Modern telemetry model; logs land in Log Analytics for querying with KQL. |
| **Security headers in config** | CSP, HSTS-style headers, `X-Frame-Options` shipped with the site, not bolted on. |

---

## Cost

The hosting (Static Web Apps Free) is **$0**. Log Analytics / Application Insights
bill per GB ingested; at this traffic it is negligible and can be capped.

---

## Learning guide

New to these concepts? Read **[docs/CONCEPTS.md](docs/CONCEPTS.md)** — it explains
every term here (in English, with Spanish notes) and how they relate.
