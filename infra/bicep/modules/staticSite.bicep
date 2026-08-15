// Azure Static Web App (Free tier) + optional custom domain.
@description('Static Web App resource name.')
param name string

@description('SWA-supported region.')
param location string

@description('Tags.')
param tags object

@description('Optional custom domain. Empty = skip.')
param customDomain string = ''

@description('Application Insights connection string, surfaced as an app setting.')
param appInsightsConnectionString string = ''

resource swa 'Microsoft.Web/staticSites@2023-12-01' = {
  name: name
  location: location
  tags: tags
  sku: {
    name: 'Free'
    tier: 'Free'
  }
  properties: {
    // We deploy content from CI (deployment token), not a linked repo build.
    allowConfigFileUpdates: true
    stagingEnvironmentPolicy: 'Enabled'
    enterpriseGradeCdnStatus: 'Disabled'
  }
}

resource swaSettings 'Microsoft.Web/staticSites/config@2023-12-01' = if (!empty(appInsightsConnectionString)) {
  parent: swa
  name: 'appsettings'
  properties: {
    APPLICATIONINSIGHTS_CONNECTION_STRING: appInsightsConnectionString
  }
}

resource domain 'Microsoft.Web/staticSites/customDomains@2023-12-01' = if (!empty(customDomain)) {
  parent: swa
  name: customDomain
  properties: {
    // 'cname-delegation' for subdomains (www), 'dns-txt-token' for apex domains.
    validationMethod: startsWith(customDomain, 'www.') ? 'cname-delegation' : 'dns-txt-token'
  }
}

output name string = swa.name
output defaultHostname string = swa.properties.defaultHostname
output resourceId string = swa.id
