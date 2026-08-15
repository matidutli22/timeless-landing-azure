<#
.SYNOPSIS
  One-time setup: create an Azure AD app registration with GitHub OIDC federated
  credentials, so GitHub Actions can authenticate to Azure WITHOUT any stored secret.

.DESCRIPTION
  Creates:
    - An App Registration + Service Principal
    - Federated credentials for: main branch, pull requests, 'production' environment
    - A Contributor role assignment at subscription scope
  Then prints the three values to save as GitHub repository *variables*.

.EXAMPLE
  ./bootstrap-oidc.ps1 -GitHubOrg "dutlimatias-boop" -GitHubRepo "timeless-landing-azure" -SubscriptionId "<sub-id>"

.NOTES
  Prerequisites: Azure CLI (`az`) installed and `az login` already done, with
  permission to create app registrations and assign roles.
#>
param(
  [Parameter(Mandatory = $true)][string]$GitHubOrg,
  [Parameter(Mandatory = $true)][string]$GitHubRepo,
  [Parameter(Mandatory = $true)][string]$SubscriptionId,
  [string]$AppName = "github-timeless-landing",
  [string]$Branch = "main",
  [string]$Environment = "production"
)

$ErrorActionPreference = "Stop"
$issuer = "https://token.actions.githubusercontent.com"
$audience = "api://AzureADTokenExchange"

Write-Host "==> Using subscription $SubscriptionId"
az account set --subscription $SubscriptionId | Out-Null
$tenantId = az account show --query tenantId -o tsv

Write-Host "==> Creating app registration '$AppName'"
$appId = az ad app create --display-name $AppName --query appId -o tsv

Write-Host "==> Ensuring service principal"
az ad sp create --id $appId 2>$null | Out-Null

# Helper: create one federated credential from a subject claim.
function New-FederatedCredential($name, $subject) {
  $params = @{
    name      = $name
    issuer    = $issuer
    subject   = $subject
    audiences = @($audience)
  } | ConvertTo-Json -Compress

  $tmp = New-TemporaryFile
  Set-Content -Path $tmp -Value $params -Encoding utf8
  Write-Host "    - $name  ($subject)"
  az ad app federated-credential create --id $appId --parameters "@$tmp" | Out-Null
  Remove-Item $tmp -Force
}

Write-Host "==> Creating federated credentials"
New-FederatedCredential "gh-branch-$Branch" "repo:${GitHubOrg}/${GitHubRepo}:ref:refs/heads/$Branch"
New-FederatedCredential "gh-pull-request"   "repo:${GitHubOrg}/${GitHubRepo}:pull_request"
New-FederatedCredential "gh-env-$Environment" "repo:${GitHubOrg}/${GitHubRepo}:environment:$Environment"

Write-Host "==> Assigning Contributor at subscription scope"
# Narrow this to a resource group scope in real environments (least privilege).
az role assignment create `
  --assignee $appId `
  --role "Contributor" `
  --scope "/subscriptions/$SubscriptionId" | Out-Null

Write-Host ""
Write-Host "============================================================"
Write-Host " Done. Add these as GitHub repository VARIABLES"
Write-Host " (Settings -> Secrets and variables -> Actions -> Variables):"
Write-Host "============================================================"
Write-Host "  AZURE_CLIENT_ID        = $appId"
Write-Host "  AZURE_TENANT_ID        = $tenantId"
Write-Host "  AZURE_SUBSCRIPTION_ID  = $SubscriptionId"
Write-Host ""
Write-Host "These are identifiers, not secrets — the trust is the OIDC federation."
