using './main.bicep'

param appName = 'timeless-landing'
param location = 'eastus2'
param environment = 'prod'

// Set to your domain once DNS is configured, e.g. 'www.timelessai.pro'.
param customDomain = ''

// Flip to true once the site is reachable to enable uptime monitoring.
param enableAvailabilityTest = false
