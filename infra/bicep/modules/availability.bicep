// Standard availability web test + metric alert (optional).
@description('Base app name.')
param appName string

@description('Region for the web test/alert.')
param location string

@description('Tags.')
param tags object

@description('Application Insights component resource id to link the test to.')
param appInsightsId string

@description('URL the test pings, e.g. https://<hostname>.')
param targetUrl string

// Azure regions from which the availability test runs.
var testLocations = [
  { Id: 'emea-nl-ams-azr' }   // West Europe
  { Id: 'us-va-ash-azr' }     // East US
]

resource webTest 'Microsoft.Insights/webtests@2022-06-15' = {
  name: 'wt-${appName}'
  location: location
  tags: union(tags, {
    // This hidden-link tag connects the web test to the App Insights component.
    'hidden-link:${appInsightsId}': 'Resource'
  })
  kind: 'standard'
  properties: {
    SyntheticMonitorId: 'wt-${appName}'
    Name: 'wt-${appName}'
    Enabled: true
    Frequency: 300
    Timeout: 30
    Kind: 'standard'
    RetryEnabled: true
    Locations: testLocations
    Request: {
      RequestUrl: targetUrl
      HttpVerb: 'GET'
    }
    ValidationRules: {
      ExpectedHttpStatusCode: 200
      SSLCheck: true
      SSLCertRemainingLifetimeCheck: 7
    }
  }
}

resource alert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: 'alert-availability-${appName}'
  location: 'global'
  tags: tags
  properties: {
    description: 'Alert when the landing page availability drops.'
    severity: 1
    enabled: true
    scopes: [ webTest.id, appInsightsId ]
    evaluationFrequency: 'PT5M'
    windowSize: 'PT15M'
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.WebtestLocationAvailabilityCriteria'
      webTestId: webTest.id
      componentId: appInsightsId
      failedLocationCount: 1
    }
  }
}

output webTestId string = webTest.id
