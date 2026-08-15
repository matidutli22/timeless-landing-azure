// ---------------------------------------------------------------------------
// Timeless Landing — Azure Static Web App (production-grade)
// Deploys: Static Web App (Free) + workspace-based Application Insights,
//          optional custom domain, optional availability test + alert.
// Scope: resource group.
// ---------------------------------------------------------------------------
targetScope = 'resourceGroup'

@description('Base name used to derive resource names. Lowercase, 2-20 chars.')
@minLength(2)
@maxLength(20)
param appName string = 'timeless-landing'

@description('Azure region for the Static Web App. Must be a SWA-supported region.')
@allowed([
  'westeurope'
  'eastus2'
  'westus2'
  'centralus'
  'eastasia'
])
param location string = 'westeurope'

@description('Region for Application Insights / Log Analytics (any region).')
param monitoringLocation string = resourceGroup().location

@description('Optional custom domain (e.g. www.timelessai.pro). Leave empty to skip.')
param customDomain string = ''

@description('Deploy an availability web test + alert. DNS/site must be reachable.')
param enableAvailabilityTest bool = false

@description('Environment label, used in tags.')
@allowed([ 'dev', 'staging', 'prod' ])
param environment string = 'prod'

var tags = {
  project: 'timeless-landing'
  environment: environment
  managedBy: 'bicep'
}

// Deterministic, globally-unique-ish SWA name.
var swaName = '${appName}-${environment}'
var uniqueSuffix = uniqueString(resourceGroup().id, appName)

// --- Monitoring (Log Analytics + Application Insights) ---------------------
module monitoring 'modules/monitoring.bicep' = {
  name: 'monitoring'
  params: {
    appName: appName
    environment: environment
    location: monitoringLocation
    tags: tags
    uniqueSuffix: uniqueSuffix
  }
}

// --- Static Web App -------------------------------------------------------
module site 'modules/staticSite.bicep' = {
  name: 'staticSite'
  params: {
    name: swaName
    location: location
    tags: tags
    customDomain: customDomain
    appInsightsConnectionString: monitoring.outputs.connectionString
  }
}

// --- Availability test + alert (optional) ---------------------------------
module availability 'modules/availability.bicep' = if (enableAvailabilityTest) {
  name: 'availability'
  params: {
    appName: appName
    location: monitoringLocation
    tags: tags
    appInsightsId: monitoring.outputs.appInsightsId
    targetUrl: 'https://${site.outputs.defaultHostname}'
  }
}

output staticWebAppName string = site.outputs.name
output defaultHostname string = site.outputs.defaultHostname
output appInsightsConnectionString string = monitoring.outputs.connectionString
