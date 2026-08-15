# Concepts — a guided tour / Guía de conceptos

> **How to use this / Cómo usarla:** each concept shows the **English term** (the
> word you'll use in an office), a plain **explicación en español**, *how it relates*
> to the others, and *where it lives in this repo*. Read top to bottom the first
> time — the order follows how the pieces stack up.

---

## 0. The mental model / El modelo mental

Think of shipping this site as **four questions**, each answered by one layer:

| Question | Layer | English name |
|---|---|---|
| *Where does it run?* | The cloud | **Azure** (subscription, resource group, region) |
| *What runs there?* | The hosting | **Azure Static Web Apps** |
| *How is that created, repeatably?* | Infrastructure | **IaC** (Bicep / Terraform) |
| *How does it get deployed automatically?* | Automation | **CI/CD** (GitHub Actions) |
| *How do we trust the automation?* | Identity | **OIDC** federated credentials |
| *How do we know it's healthy?* | Operations | **Observability** (App Insights) |

Everything below is one of these layers explained. They stack: **Identity** lets
**CI/CD** talk to **the cloud**, where **IaC** builds **hosting**, watched by
**observability**.

---

## 1. Cloud fundamentals / Fundamentos de la nube

- **Subscription** — *Suscripción.* The billing + security boundary in Azure.
  Everything you create lives inside one subscription. *En una oficina:* "deploy it
  to the dev subscription".

- **Resource** — *Recurso.* Any single thing Azure manages: a web app, a database,
  a monitoring component. In this repo, the Static Web App and Application Insights
  are resources.

- **Resource Group (RG)** — *Grupo de recursos.* A folder that groups related
  resources so they share a lifecycle (create/delete together). Here: everything
  goes in `rg-timeless-landing-prod`.

- **Region** — *Región.* The physical datacenter location (e.g. `westeurope`).
  You pick it for latency, cost, and data-residency reasons.

**How they relate:** *Subscription ▸ Resource Group ▸ Resources*, each region-placed.
This is the container hierarchy everything else sits in.

---

## 2. The hosting: Azure Static Web Apps / El hosting

- **Static site** — *Sitio estático.* HTML/CSS/JS files served as-is, with no server
  code generating pages. Fast, cheap, secure. Our `src/` folder is exactly this.

- **Azure Static Web Apps (SWA)** — the Azure service purpose-built to host static
  sites. It gives you a **CDN**, free **SSL**, and **preview environments** out of
  the box. Netlify and Cloudflare Pages are the equivalents you already used.

- **CDN (Content Delivery Network)** — *Red de distribución de contenido.* Copies of
  your files cached in many locations worldwide so visitors download from a nearby
  server. Makes the site fast globally.

- **SSL/TLS certificate** — *Certificado.* What makes the padlock and `https://`
  work — it encrypts traffic. SWA issues and renews one **managed** certificate for
  free ("managed" = Azure handles renewal, you don't).

- **Custom domain** — *Dominio propio* (e.g. `www.timelessai.pro`) instead of the
  default `*.azurestaticapps.net`.

- **DNS** — *Sistema de nombres.* The phonebook of the internet: maps a domain name
  to a server. To use a custom domain you add DNS records (**CNAME** for subdomains,
  **TXT** for verification of apex domains). *This is exactly what broke on
  `timelessai.pro` — the DNS record stopped pointing anywhere.*

- **`staticwebapp.config.json`** — SWA's config file for **routes**, **security
  headers**, and the **404 fallback**. Lives in `src/`.

**How they relate:** SWA *is* the hosting; CDN + SSL + custom domain + DNS are the
things that make that hosting reachable and fast under your own name.

---

## 3. Infrastructure as Code (IaC) / Infraestructura como código

- **Infrastructure as Code** — *Infraestructura como código.* Describing your cloud
  resources in text files you commit to git, instead of clicking in a portal. The
  file **is** the source of truth; you can review it, diff it, and recreate the whole
  environment from scratch. **This is the single most important DevOps idea here.**

- **Declarative** — *Declarativo.* You describe the **desired end state** ("I want a
  Free Static Web App named X") and the tool figures out the steps. The opposite is
  **imperative** (you write the step-by-step commands). Bicep and Terraform are both
  declarative.

- **Idempotency** — *Idempotencia.* Running the same IaC twice gives the same result;
  it won't create duplicates. If the resource already matches, nothing changes. This
  is what makes re-running safe.

- **Bicep** — Azure's native IaC language. Concise, Azure-only. Compiles down to ARM
  (Azure Resource Manager) templates. In this repo: `infra/bicep/`.

- **Terraform** — a multi-cloud IaC tool by HashiCorp, using the **HCL** language.
  Works with AWS, GCP, Azure, etc. Extremely common in job postings. In this repo:
  `infra/terraform/`.

- **Module** — *Módulo.* A reusable, parameterized chunk of IaC. We split monitoring,
  the static site, and the availability test into separate Bicep modules — like
  functions for infrastructure.

- **Parameters / Variables** — *Parámetros.* Inputs that make the template reusable
  (e.g. `location`, `environment`) so the same code deploys dev *and* prod.

- **State** — *Estado.* (Terraform-specific.) A file Terraform keeps recording what it
  has created, so it knows the difference between "desired" and "actual". Teams store
  it **remotely** (locked) so two people don't corrupt it. Bicep is *stateless* — it
  reads the live state from Azure each time. *This is why you don't run Bicep and
  Terraform against the same resources — their views of "what exists" collide.*

- **`what-if` (Bicep) / `plan` (Terraform)** — *Vista previa.* A dry run that shows
  what **would** change before you apply it. The infrastructure equivalent of a code
  diff / pull-request review. We run it on every PR.

**How they relate:** IaC is the concept; Bicep and Terraform are two languages that
implement it; modules/parameters keep it reusable; state and `what-if`/`plan` keep it
safe.

---

## 4. CI/CD & GitHub Actions / Integración y despliegue continuos

- **CI — Continuous Integration** — *Integración continua.* Automatically building
  and checking code every time it changes (here: validating the IaC, running
  `what-if`).

- **CD — Continuous Deployment/Delivery** — *Despliegue continuo.* Automatically
  releasing those changes (here: deploying infra + site on push to `main`).

- **Pipeline** — *Tubería / flujo.* The end-to-end automated sequence from commit to
  live. Our pipeline = validate → deploy infra → deploy app.

- **GitHub Actions** — GitHub's built-in CI/CD system. Alternatives: Azure DevOps
  Pipelines, GitLab CI, Jenkins.

- **Workflow** — a pipeline defined in a YAML file under `.github/workflows/`. We
  have two: `deploy.yml` and `pr-preview.yml`.

- **Trigger / event** — *Disparador.* What starts a workflow: `on: push`, `on:
  pull_request`, or manual `workflow_dispatch`.

- **Job** — a group of steps that runs on one **runner** (a fresh virtual machine).
  Jobs can depend on each other (`needs:`).

- **Step** — a single command or **action** within a job.

- **Action** — a reusable building block (e.g. `azure/login`, `actions/checkout`).
  Think npm packages for pipelines.

- **Environment** — *Entorno.* A named target (`production`) that can carry
  protection rules (approvals) and its own variables.

- **Preview / staging environment** — *Entorno de vista previa.* A temporary copy of
  the site deployed per pull request, with its own URL, so reviewers see the change
  live before merge. Torn down on close.

**How they relate:** A **workflow** is triggered by an **event**, runs **jobs** made
of **steps** (which call **actions**) on a **runner**, targeting an **environment**.
Together, CI + CD = the pipeline.

---

## 5. Identity & security / Identidad y seguridad

This is the part that most signals seniority. Learn it well.

- **Authentication (authN)** vs **Authorization (authZ)** — *Autenticación* = proving
  **who** you are; *autorización* = what you're **allowed** to do. Different things,
  often confused.

- **Service Principal** — *Identidad de servicio.* A non-human identity that an app or
  pipeline uses to log in to Azure (a "robot user").

- **The old way: client secret** — a password for the service principal, stored in
  GitHub. Problem: it's a long-lived secret that can leak and must be rotated.

- **OIDC (OpenID Connect) / Federated identity** — *Identidad federada.* The modern
  way: GitHub and Azure establish **trust** ahead of time. At run time, GitHub hands
  Azure a **short-lived token** proving "this run really is from repo X, branch
  main". Azure exchanges it for a temporary access token. **No secret is ever
  stored.** This is the headline feature of this project.

- **Federated credential** — the specific trust rule: "accept tokens from
  `repo:org/repo:ref:refs/heads/main`". We create three (branch, pull request,
  environment) in `bootstrap-oidc.ps1`.

- **RBAC — Role-Based Access Control** — *Control de acceso basado en roles.* You grant
  identities **roles** (like `Contributor`, `Reader`) at a **scope** (subscription,
  resource group, resource).

- **Least privilege** — *Mínimo privilegio.* Grant only the access actually needed,
  at the narrowest scope. (Our script uses subscription-scope Contributor for
  simplicity and notes it should be narrowed to the resource group.)

- **Secrets vs Variables (GitHub)** — **Secrets** are encrypted (passwords, tokens).
  **Variables** are plain identifiers (like a client ID). We store the Azure IDs as
  **variables** *because with OIDC they aren't sensitive* — the trust is the
  federation, not the ID.

- **Deployment token** — SWA's own key to publish content. We never store it: the
  pipeline fetches it at run time via `az staticwebapp secrets list` and masks it.

**How they relate:** OIDC handles **authN** (GitHub proves who it is, no secret);
RBAC handles **authZ** (what that identity may do); least privilege keeps authZ tight.

---

## 6. Observability / Observabilidad

- **Observability / Monitoring** — *Observabilidad.* Being able to answer "is it
  working, and if not, why?" from the outside.

- **Application Insights** — Azure's application monitoring service (part of Azure
  Monitor). Collects telemetry: requests, failures, availability.

- **Log Analytics workspace** — the store where logs/metrics land. App Insights is
  now **workspace-based**, meaning its data lives here.

- **KQL (Kusto Query Language)** — *Lenguaje de consulta.* How you query those logs
  ("show me all failed requests in the last hour"). SQL-like.

- **Metric vs Log** — a **metric** is a number over time (availability %); a **log**
  is a timestamped event record. Different shapes, different uses.

- **Availability test** — *Prueba de disponibilidad.* A synthetic check that pings
  your site from several regions on a schedule and verifies it returns `200 OK` with
  a valid certificate. *This is the automated version of the `curl` checks we ran by
  hand to find the outage.*

- **Alert** — *Alerta.* A rule that notifies you when a metric crosses a threshold
  (e.g. the availability test fails from ≥1 location).

**How they relate:** the **availability test** produces a **metric**, stored via
**App Insights** in a **Log Analytics** workspace (queryable with **KQL**); an
**alert** watches that metric and tells you when something breaks.

---

## 7. Putting it together — the deploy story / El recorrido completo

Narrate this in an interview and you've demonstrated the whole stack:

1. I push a commit to **`main`** → a **GitHub Actions workflow** is **triggered**.
2. The workflow authenticates to Azure with **OIDC** — a short-lived token, **no
   stored secret**.
3. It runs **`what-if`** to preview infra changes, then deploys the **Bicep**
   template, which is **idempotent** and **declarative**.
4. Bicep creates a **Resource Group** with a **Static Web App**, **Application
   Insights**, and a **Log Analytics** workspace.
5. The pipeline fetches the SWA **deployment token** at run time and uploads the
   **static site** from `src/`.
6. **Pull requests** get their own **preview environment** with a temporary URL.
7. An **availability test** pings the live site and **alerts** me if it goes down.

---

## 8. Office English — phrases you'll actually use / Frases para la oficina

- "Let me **spin up** the infrastructure." (create it)
- "I'll **tear it down** after." (delete it)
- "Can you **review the `what-if` / the plan** before I apply?"
- "It's **idempotent**, so re-running is safe."
- "We auth with **OIDC**, so there are **no secrets to rotate**."
- "That change should go through the **pipeline**, not a manual deploy."
- "Let's **scope it down to least privilege**."
- "The **preview environment** is up on the PR if you want to check it."
- "It's **failing in CI** — let me check the **workflow run**."
- "Is this **provisioned via IaC**, or was it clicked in the portal?"

---

*Tip: the fastest way to make all of this stick is to actually run it once against a
free Azure subscription, then break something on purpose (e.g. delete the DNS record)
and watch the availability alert fire.*
