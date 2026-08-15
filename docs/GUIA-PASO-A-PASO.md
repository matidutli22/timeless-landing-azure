# Guía paso a paso — Timeless Landing en Azure

> **Para usar en cualquier chat / En este repo.** Seguí las fases en orden. Cada
> paso tiene: **[Hacé]** (la acción concreta) y **[Aprendé]** (qué es, con el
> término en inglés que usarías en una oficina). Si algo falla, copiá el error y
> pedí ayuda — ahí conviene volver a Claude Code.

> **Si vas a pegar esto en un chat nuevo**, arrancá con este mensaje:
> *"Sos mi tutor de Azure/DevOps. Guiame paso a paso por esta guía, un paso a la vez,
> esperá a que confirme cada paso antes de seguir, y explicame cada concepto en
> inglés con la traducción al español. Empecemos por la Fase 0."* — y pegá la guía.

---

## Fase 0 — Preparar la máquina / Prerequisites

### 0.1 Crear la cuenta de Azure
**[Hacé]** Andá a [azure.microsoft.com/free](https://azure.microsoft.com/free) → creá
una cuenta. El **free trial** incluye ~$200 USD de crédito por 30 días + servicios
gratis. Necesitás una tarjeta para verificar identidad (no te cobran en el trial).

**[Aprendé]**
- **Subscription** (*suscripción*): el límite de facturación y seguridad. Todo lo que
  creás vive dentro de una subscription.
- **Tenant** (*inquilino*): tu organización/identidad en Azure Active Directory
  (ahora **Microsoft Entra ID**). Una cuenta puede tener varias subscriptions dentro
  de un tenant.

### 0.2 Instalar Azure CLI
**[Hacé]** En PowerShell (Windows):
```powershell
winget install --exact --id Microsoft.AzureCLI
```
Cerrá y reabrí PowerShell, y verificá:
```powershell
az version
```

**[Aprendé]** **CLI (Command-Line Interface)** = *interfaz de línea de comandos*. `az`
es la herramienta oficial para manejar Azure desde la terminal (en vez del portal
web). Todo lo que se hace clickeando se puede hacer con `az` — y eso es lo
reproducible.

### 0.3 (Opcional) Instalar Terraform
**[Hacé]**
```powershell
winget install --exact --id Hashicorp.Terraform
terraform version
```
> Solo si vas a probar el camino Terraform además de Bicep. Podés saltearlo al inicio.

### 0.4 Tener Git y cuenta de GitHub
**[Hacé]** Verificá `git --version`. Si no lo tenés: `winget install --id Git.Git`.
Creá una cuenta en [github.com](https://github.com) si no tenés.

**[Aprendé]** **Git** = control de versiones (historial de cambios). **GitHub** = donde
se hospeda ese repositorio en la nube y donde correrá el pipeline.

---

## Fase 1 — Subir el código a GitHub / Push the code

### 1.1 Crear el repositorio
**[Hacé]** En GitHub → **New repository** → nombre `timeless-landing-azure` →
**Private** (o Public si querés mostrarlo) → **sin** README (ya tenés uno) → Create.

**[Aprendé]** **Repository (repo)** = *repositorio*, el proyecto versionado.
**Public/Private** = quién lo puede ver.

### 1.2 Inicializar y subir
**[Hacé]** En la carpeta del proyecto (`timeless-landing-azure`), en PowerShell:
```powershell
git init
git add .
git commit -m "Initial commit: Azure SWA with IaC and CI/CD"
git branch -M main
git remote add origin https://github.com/<TU-USUARIO>/timeless-landing-azure.git
git push -u origin main
```

**[Aprendé]**
- **Commit** = una foto guardada de los cambios, con mensaje.
- **Branch** (*rama*) `main` = la línea principal del código.
- **Remote** (*remoto*) `origin` = el repo en GitHub al que apuntás.
- **Push** = subir tus commits al remoto.

> ⚠️ El push a `main` intentará **disparar el pipeline**, pero va a fallar hasta que
> conectes Azure (Fase 2). Es esperable.

---

## Fase 2 — Conectar GitHub con Azure sin secretos / OIDC

Esta es la fase estrella. Prestale atención — es lo que te diferencia.

### 2.1 Loguearte en Azure
**[Hacé]**
```powershell
az login
```
Se abre el navegador, elegís tu cuenta. Después mirá tu subscription:
```powershell
az account show --query "{name:name, id:id, tenant:tenantId}" -o table
```
Copiá el **id** (subscription ID).

### 2.2 Correr el bootstrap de OIDC
**[Hacé]** (reemplazá los valores):
```powershell
./scripts/bootstrap-oidc.ps1 -GitHubOrg "<TU-USUARIO>" -GitHubRepo "timeless-landing-azure" -SubscriptionId "<TU-SUB-ID>"
```
Al final imprime 3 valores: `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
`AZURE_SUBSCRIPTION_ID`. Guardalos.

**[Aprendé]**
- **Service Principal** = *identidad de servicio*: un "usuario robot" que usa el
  pipeline para entrar a Azure.
- **OIDC / Federated identity** = *identidad federada*: GitHub y Azure se confían de
  antemano; en cada corrida GitHub entrega un **token de vida corta**. **No se guarda
  ningún secreto.** Ese es el punto.
- **Federated credential** = la regla de confianza ("acepto tokens del repo X, rama
  main"). El script crea 3: rama, pull request, y environment.
- **RBAC (Role-Based Access Control)** = das **roles** (ej. `Contributor`) en un
  **scope** (ej. la subscription).
- **Least privilege** = *mínimo privilegio*: dar solo el acceso necesario.

### 2.3 Cargar las GitHub Variables
**[Hacé]** En GitHub → tu repo → **Settings → Secrets and variables → Actions →
pestaña Variables → New repository variable**. Creá las 3:
`AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`.

**[Aprendé]** **Secrets vs Variables**: los **secrets** se encriptan (contraseñas,
tokens); las **variables** son identificadores en texto plano. Estos van como
**variables** porque con OIDC **no son sensibles** — la confianza es la federación, no
el ID.

---

## Fase 3 — Primer despliegue / First deploy

### 3.1 Disparar el pipeline
**[Hacé]** Opción A: hacé un cambio chico y push a `main`. Opción B: en GitHub →
pestaña **Actions** → workflow **Deploy (main)** → **Run workflow**.

### 3.2 Mirar la corrida
**[Hacé]** En **Actions**, abrí la corrida y mirá los jobs pasar: *Validate → Deploy
infrastructure → Deploy site content*.

**[Aprendé]**
- **Pipeline** = la secuencia automática de commit → producción.
- **Workflow** = el pipeline definido en YAML (`.github/workflows/`).
- **Trigger / event** = lo que lo dispara (`push`, `pull_request`, manual).
- **Job** = grupo de pasos en un **runner** (una VM temporal). **Step** = un comando.
- **Action** = bloque reusable (ej. `azure/login`).
- **`what-if`** = *vista previa* de los cambios de infra antes de aplicarlos. El
  "diff" de la infraestructura.

### 3.3 Abrir el sitio
**[Hacé]** Cuando termine, buscá la URL:
```powershell
az staticwebapp show -n timeless-landing-prod -g rg-timeless-landing-prod --query "defaultHostname" -o tsv
```
Abrí `https://<eso>` en el navegador. **Tu sitio está vivo en Azure.** 🎉

**[Aprendé]**
- **Resource Group** = *grupo de recursos* (`rg-timeless-landing-prod`): la carpeta que
  agrupa todo.
- **Azure Static Web Apps (SWA)** = el servicio de hosting de sitios estáticos, con
  **CDN** y **SSL** gratis.
- **Deployment token** = la llave para publicar contenido; el pipeline la busca en el
  momento y la enmascara, nunca la guarda.

---

## Fase 4 — Ver DevOps en acción / See it work

### 4.1 Preview environment por Pull Request
**[Hacé]** Creá una rama, cambiá un texto en `src/index.html`, push, y abrí un
**Pull Request** contra `main`. El workflow `PR preview` despliega una **copia con
URL propia** y comenta el link en el PR.

**[Aprendé]** **Pull Request (PR)** = propuesta de cambio revisable. **Preview /
staging environment** = *entorno de vista previa*: una copia temporal del sitio por
cada PR, que se borra al cerrarlo. Así se revisa un cambio *en vivo* antes de mergear.

### 4.2 Observabilidad
**[Hacé]** En el portal de Azure, abrí el recurso **Application Insights**
(`appi-...`). Para activar el chequeo de uptime, poné `enableAvailabilityTest = true`
en `infra/bicep/main.bicepparam`, y push.

**[Aprendé]**
- **Observability / Monitoring** = poder responder "¿anda? y si no, ¿por qué?".
- **Application Insights** = el servicio de monitoreo de la app.
- **Log Analytics** = donde se guardan los logs; se consultan con **KQL** (lenguaje
  tipo SQL).
- **Availability test** = *prueba de disponibilidad*: pinguea el sitio cada X minutos
  desde varias regiones (la versión automática del `curl` que hicimos a mano).
- **Alert** = *alerta*: te avisa cuando una métrica cruza un umbral.

---

## Fase 5 — (Opcional) Dominio propio / Custom domain

**[Hacé]** Poné `customDomain = 'www.tudominio.com'` en el `.bicepparam`, deploy, y
agregá el registro **CNAME** que te pide Azure en tu proveedor de DNS.

**[Aprendé]** **DNS** = la "guía telefónica" que mapea el nombre a un servidor.
**CNAME** (subdominios) y **TXT** (verificación de dominios apex). *Esto es
exactamente lo que se rompió en `timelessai.pro`.*

---

## Fase 6 — (Opcional) El camino Terraform / The Terraform path

**[Hacé]** Como alternativa a Bicep (¡no las dos a la vez sobre los mismos recursos!):
```powershell
cd infra/terraform
terraform init      # descarga el provider de Azure
terraform plan      # vista previa (el "what-if" de Terraform)
terraform apply     # crea/actualiza
```

**[Aprendé]**
- **Terraform** = IaC multi-cloud (AWS/GCP/Azure), lenguaje **HCL**. Muy pedido.
- **`init`** = prepara el directorio y baja providers. **`plan`** = vista previa.
  **`apply`** = aplica.
- **State** = *estado*: archivo donde Terraform anota qué creó. En equipos se guarda
  **remoto y con lock**. Bicep no usa state (lee el estado vivo de Azure).

---

## Checklist final

- [ ] Cuenta Azure + CLI instalado
- [ ] Repo en GitHub con el código
- [ ] OIDC configurado + 3 variables cargadas
- [ ] Pipeline verde en Actions
- [ ] Sitio abierto en la URL de Azure
- [ ] Un PR con su preview environment
- [ ] (Opcional) Availability test / dominio / Terraform

Cuando tengas los primeros 5 tildados, ya tenés un portfolio piece real que podés
mostrar en una entrevista. El paso extra que impresiona: **rompé algo a propósito**
(borrá el registro DNS) y mostrá cómo la alerta se dispara.
