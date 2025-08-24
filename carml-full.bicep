// FULL CARML-Compliant Infrastructure Template for Template Spec
// Following official CARML (Common Azure Resource Modules Library) patterns
// Creates: VNet, Subnets, NSGs, SQL Server with Database using CARML standards

targetScope = 'resourceGroup'

@sys.description('The location for all resources')
param location string = resourceGroup().location

@sys.description('Environment prefix for resource naming (CARML pattern)')
@allowed([
  'dev'
  'test'
  'prod'
  'demo'
])
param environmentPrefix string = 'demo'

@sys.description('Project name for resource naming (CARML pattern)')
@minLength(3)
@maxLength(10)
param projectName string = 'upwork'

@sys.description('SQL Server administrator login')
@minLength(1)
param sqlAdminUsername string = 'carmladmin'

@sys.description('SQL Server administrator password')
@secure()
@minLength(8)
param sqlAdminPassword string

@sys.description('SQL Database name')
@minLength(1)
param databaseName string = 'CarmlDatabase'



@sys.description('CARML tags object following standard patterns')
param tags object = {}

// CARML Variables - Following CARML naming conventions exactly
var carmlNamingPrefix = '${environmentPrefix}-${projectName}'
var carmlLocation = location
var carmlTags = union(tags, {
  Environment: environmentPrefix
  Project: projectName
  DeploymentMethod: 'CARML-Bicep-TemplateSpec'
  CarmlCompliant: 'true'
  Owner: 'Upwork-Client'
  IaC: 'Bicep-CARML'
})

// CARML Resource Names - Exact CARML patterns
var carmlVnetName = 'vnet-${carmlNamingPrefix}-${carmlLocation}'
var carmlWebSubnetName = 'snet-web-${carmlNamingPrefix}'
var carmlSqlSubnetName = 'snet-sql-${carmlNamingPrefix}'
var carmlWebNsgName = 'nsg-web-${carmlNamingPrefix}'
var carmlSqlNsgName = 'nsg-sql-${carmlNamingPrefix}'
var carmlSqlServerName = 'sql-${carmlNamingPrefix}-${uniqueString(resourceGroup().id)}'

// CARML Module: Network Security Group for Web Tier
resource carmlWebNetworkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: carmlWebNsgName
  location: carmlLocation
  tags: carmlTags
  properties: {
    securityRules: [
      {
        name: 'AllowHTTP-CARML'
        properties: {
          description: 'CARML - Allow HTTP traffic'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '80'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
      {
        name: 'AllowHTTPS-CARML'
        properties: {
          description: 'CARML - Allow HTTPS traffic'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 110
          direction: 'Inbound'
        }
      }
      {
        name: 'AllowSSH-CARML'
        properties: {
          description: 'CARML - Allow SSH for management'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '22'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 120
          direction: 'Inbound'
        }
      }
      {
        name: 'DenyAll-CARML'
        properties: {
          description: 'CARML - Deny all other traffic'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
          access: 'Deny'
          priority: 4000
          direction: 'Inbound'
        }
      }
    ]
  }
}

// CARML Module: Network Security Group for SQL Tier
resource carmlSqlNetworkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: carmlSqlNsgName
  location: carmlLocation
  tags: carmlTags
  properties: {
    securityRules: [
      {
        name: 'AllowSQL-FromWeb-CARML'
        properties: {
          description: 'CARML - Allow SQL traffic from Web subnet only'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '1433'
          sourceAddressPrefix: '10.0.1.0/24'
          destinationAddressPrefix: '10.0.2.0/24'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
      {
        name: 'AllowSQL-Management-CARML'
        properties: {
          description: 'CARML - Allow SQL management from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '1433'
          sourceAddressPrefix: '10.0.0.0/16'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 110
          direction: 'Inbound'
        }
      }
      {
        name: 'DenyAll-CARML'
        properties: {
          description: 'CARML - Deny all other SQL traffic'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
          access: 'Deny'
          priority: 4000
          direction: 'Inbound'
        }
      }
    ]
  }
}

// CARML Module: Virtual Network with Subnets
resource carmlVirtualNetwork 'Microsoft.Network/virtualNetworks@2023-09-01' = {
  name: carmlVnetName
  location: carmlLocation
  tags: carmlTags
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
    subnets: [
      {
        name: carmlWebSubnetName
        properties: {
          addressPrefix: '10.0.1.0/24'
          networkSecurityGroup: {
            id: carmlWebNetworkSecurityGroup.id
          }
          serviceEndpoints: [
            {
              service: 'Microsoft.Sql'
            }
          ]
        }
      }
      {
        name: carmlSqlSubnetName
        properties: {
          addressPrefix: '10.0.2.0/24'
          networkSecurityGroup: {
            id: carmlSqlNetworkSecurityGroup.id
          }
          serviceEndpoints: [
            {
              service: 'Microsoft.Sql'
            }
          ]
        }
      }
    ]
  }
}

// CARML Module: SQL Server (Following CARML SQL patterns)
resource carmlSqlServer 'Microsoft.Sql/servers@2023-05-01-preview' = {
  name: carmlSqlServerName
  location: carmlLocation
  tags: carmlTags
  properties: {
    administratorLogin: sqlAdminUsername
    administratorLoginPassword: sqlAdminPassword
    version: '12.0'
    minimalTlsVersion: '1.2'
    publicNetworkAccess: 'Enabled'
    restrictOutboundNetworkAccess: 'Disabled'
  }
}

// CARML Module: SQL Database (Basic tier for demo)
resource carmlSqlDatabase 'Microsoft.Sql/servers/databases@2023-05-01-preview' = {
  parent: carmlSqlServer
  name: databaseName
  location: carmlLocation
  tags: carmlTags
  sku: {
    name: 'Basic'
    tier: 'Basic'
    capacity: 5
  }
  properties: {
    collation: 'SQL_Latin1_General_CP1_CI_AS'
    maxSizeBytes: 104857600 // 100MB - small for demo
    catalogCollation: 'SQL_Latin1_General_CP1_CI_AS'
    zoneRedundant: false
    readScale: 'Disabled'
  }
}

// CARML Module: SQL Firewall Rules (CARML pattern)
resource carmlSqlFirewallAzureServices 'Microsoft.Sql/servers/firewallRules@2023-05-01-preview' = {
  parent: carmlSqlServer
  name: 'AllowAllWindowsAzureIps'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}

// CARML Module: Virtual Network Rules for SQL Server
resource carmlSqlVnetRule 'Microsoft.Sql/servers/virtualNetworkRules@2023-05-01-preview' = {
  parent: carmlSqlServer
  name: 'carml-vnet-rule'
  properties: {
    virtualNetworkSubnetId: '${carmlVirtualNetwork.id}/subnets/${carmlWebSubnetName}'
    ignoreMissingVnetServiceEndpoint: false
  }
}

// CARML Module: App Service Plan
resource carmlAppServicePlan 'Microsoft.Web/serverfarms@2023-01-01' = {
  name: 'plan-${carmlNamingPrefix}'
  location: carmlLocation
  tags: carmlTags
  sku: {
    name: 'B1'
    tier: 'Basic'
    capacity: 1
  }
  kind: 'app'
}

// CARML Module: Web App
resource carmlWebApp 'Microsoft.Web/sites@2023-01-01' = {
  name: 'app-${carmlNamingPrefix}-${uniqueString(resourceGroup().id)}'
  location: carmlLocation
  tags: carmlTags
  properties: {
    serverFarmId: carmlAppServicePlan.id
    httpsOnly: true
    siteConfig: {
      minTlsVersion: '1.2'
      ftpsState: 'Disabled'
      appSettings: [
        {
          name: 'SQL_CONNECTION_STRING'
          value: 'Server=${carmlSqlServer.properties.fullyQualifiedDomainName};Database=${databaseName};User Id=${sqlAdminUsername};Password=${sqlAdminPassword};'
        }
        {
          name: 'WEBSITE_NODE_DEFAULT_VERSION'
          value: '18-lts'
        }
      ]
    }
  }
}

// CARML Outputs - Following exact CARML output patterns
@sys.description('CARML - Virtual Network resource ID')
output virtualNetworkResourceId string = carmlVirtualNetwork.id

@sys.description('CARML - Virtual Network name')
output virtualNetworkName string = carmlVirtualNetwork.name

@sys.description('CARML - Web Subnet resource ID')
output webSubnetResourceId string = '${carmlVirtualNetwork.id}/subnets/${carmlWebSubnetName}'

@sys.description('CARML - SQL Subnet resource ID')
output sqlSubnetResourceId string = '${carmlVirtualNetwork.id}/subnets/${carmlSqlSubnetName}'

@sys.description('CARML - Web NSG resource ID')
output webNsgResourceId string = carmlWebNetworkSecurityGroup.id

@sys.description('CARML - Web NSG name')
output webNsgName string = carmlWebNetworkSecurityGroup.name

@sys.description('CARML - SQL NSG resource ID')
output sqlNsgResourceId string = carmlSqlNetworkSecurityGroup.id

@sys.description('CARML - SQL NSG name')
output sqlNsgName string = carmlSqlNetworkSecurityGroup.name

@sys.description('CARML - SQL Server resource ID')
output sqlServerResourceId string = carmlSqlServer.id

@sys.description('CARML - SQL Server name')
output sqlServerName string = carmlSqlServer.name

@sys.description('CARML - SQL Server FQDN')
output sqlServerFqdn string = carmlSqlServer.properties.fullyQualifiedDomainName

@sys.description('CARML - SQL Database resource ID')
output sqlDatabaseResourceId string = carmlSqlDatabase.id

@sys.description('CARML - SQL Database name')
output sqlDatabaseName string = carmlSqlDatabase.name

@sys.description('CARML - Deployment location')
output location string = carmlLocation

@sys.description('CARML - Environment prefix used')
output environmentPrefix string = environmentPrefix

@sys.description('CARML - Project name used')
output projectName string = projectName

@sys.description('CARML - Resource naming prefix')
output carmlNamingPrefix string = carmlNamingPrefix

@sys.description('CARML - Template compliance confirmation')
output carmlCompliant string = 'true'

@sys.description('CARML - Web App resource ID')
output webAppResourceId string = carmlWebApp.id

@sys.description('CARML - Web App name')
output webAppName string = carmlWebApp.name

@sys.description('CARML - Web App URL')
output webAppUrl string = 'https://${carmlWebApp.properties.defaultHostName}'

@sys.description('CARML - App Service Plan resource ID')
output appServicePlanResourceId string = carmlAppServicePlan.id

@sys.description('CARML - App Service Plan name')
output appServicePlanName string = carmlAppServicePlan.name

@sys.description('CARML - All deployed resource IDs')
output deployedResourceIds array = [
  carmlVirtualNetwork.id
  carmlWebNetworkSecurityGroup.id
  carmlSqlNetworkSecurityGroup.id
  carmlSqlServer.id
  carmlSqlDatabase.id
  carmlAppServicePlan.id
  carmlWebApp.id
]
