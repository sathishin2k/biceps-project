# CARML Template Spec Deployment

CARML-based Azure infrastructure deployment using Template Specs with PowerShell.

## Infrastructure Overview

**CARML-Compliant Resources:**
- Virtual Network with CARML naming
- 2 Subnets (Web + SQL tiers)
- 2 Network Security Groups with security rules
- SQL Server with CARML configuration
- SQL Database (Basic tier)
- App Service Plan (Basic tier)
- Web App connected to SQL Database
- Virtual Network Rules and Service Endpoints

## Project Files

```
├── carml-full.bicep          # CARML-compliant Bicep template
├── parameters.json           # Parameter file with defaults
└── README.md                 # This documentation
```

## PowerShell Deployment Commands

### Prerequisites
```powershell
# Install Azure PowerShell (if needed)
Install-Module -Name Az -Force -AllowClobber

# Add Bicep to PATH (if needed)
$env:PATH += ";$env:USERPROFILE\.azure\bin"
```

### Step 1: Connect to Azure
```powershell
Connect-AzAccount
Set-AzContext -SubscriptionId "0d701a88-363b-4c8a-919e-381adaa590e2"
```

### Step 2: Create Template Spec
```powershell
# Create Template Spec resource group
New-AzResourceGroup -Name "rg-templatespec" -Location "westus"

# Add Bicep to PATH (if needed)
$env:PATH += ";$env:USERPROFILE\.azure\bin"

# Create Template Spec
New-AzTemplateSpec -ResourceGroupName "rg-templatespec" -Name "carml-infrastructure" -Version "1.0" -Location "westus" -TemplateFile "carml-full.bicep"
```

### Step 3: Deploy Infrastructure
```powershell
# Create target resource group
New-AzResourceGroup -Name "rg-carml-deploy" -Location "westus"

# Deploy from Template Spec using parameters file
New-AzResourceGroupDeployment -ResourceGroupName "rg-carml-deploy" -TemplateSpecId "/subscriptions/0d701a88-363b-4c8a-919e-381adaa590e2/resourceGroups/rg-templatespec/providers/Microsoft.Resources/templateSpecs/carml-infrastructure/versions/1.0" -TemplateParameterFile "parameters.json"
```

## Multi-Environment Deployment

### Development Environment
```powershell
New-AzResourceGroup -Name "rg-dev" -Location "westus"
New-AzResourceGroupDeployment -ResourceGroupName "rg-dev" -TemplateSpecId "/subscriptions/0d701a88-363b-4c8a-919e-381adaa590e2/resourceGroups/rg-templatespec/providers/Microsoft.Resources/templateSpecs/carml-infrastructure/versions/1.0" -environmentPrefix "dev" -projectName "myapp" -sqlAdminPassword (ConvertTo-SecureString "DevPassword123!" -AsPlainText -Force)
```

### Production Environment
```powershell
New-AzResourceGroup -Name "rg-prod" -Location "centralus"
New-AzResourceGroupDeployment -ResourceGroupName "rg-prod" -TemplateSpecId "/subscriptions/0d701a88-363b-4c8a-919e-381adaa590e2/resourceGroups/rg-templatespec/providers/Microsoft.Resources/templateSpecs/carml-infrastructure/versions/1.0" -environmentPrefix "prod" -projectName "myapp" -sqlAdminPassword (ConvertTo-SecureString "ProdPassword123!" -AsPlainText -Force)
```

## Template Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `location` | string | `resourceGroup().location` | Azure region |
| `environmentPrefix` | string | `demo` | Environment prefix (dev/test/prod) |
| `projectName` | string | `upwork` | Project name for CARML naming |
| `sqlAdminUsername` | string | `carmladmin` | SQL Server admin username |
| `sqlAdminPassword` | securestring | *Required* | SQL Server admin password |
| `databaseName` | string | `CarmlDatabase` | SQL Database name |
| `tags` | object | `{}` | Resource tags |

## Deployment Verification

### Check Deployment Status
```powershell
Get-AzResourceGroupDeployment -ResourceGroupName "rg-carml-deploy"
```

### List Deployed Resources
```powershell
Get-AzResource -ResourceGroupName "rg-carml-deploy" | Select-Object Name, ResourceType
```

### View Template Spec
```powershell
Get-AzTemplateSpec -ResourceGroupName "rg-templatespec" -Name "carml-infrastructure"
```

### Access Web Application
After deployment, the web app URL will be in the outputs:
```powershell
# Get web app URL from deployment outputs
$deployment = Get-AzResourceGroupDeployment -ResourceGroupName "rg-carml-deploy" | Select-Object -First 1
$webAppUrl = $deployment.Outputs.webAppUrl.Value
Write-Host "Web App URL: $webAppUrl"
```

## CARML Naming Convention

Resources follow strict CARML patterns:
- Virtual Network: `vnet-demo-upwork-westus`
- Web Subnet: `snet-web-demo-upwork`
- SQL Subnet: `snet-sql-demo-upwork`
- Web NSG: `nsg-web-demo-upwork`
- SQL NSG: `nsg-sql-demo-upwork`
- SQL Server: `sql-demo-upwork-{unique}`
- App Service Plan: `plan-demo-upwork`
- Web App: `app-demo-upwork-{unique}`

## Cleanup Commands

### Remove Deployment
```powershell
Remove-AzResourceGroup -Name "rg-carml-deploy" -Force
```

### Remove Template Spec
```powershell
Remove-AzResourceGroup -Name "rg-templatespec" -Force
```

## Benefits

- Cloud-based deployment using Template Spec
- CARML compliant naming and structure
- Reusable across environments
- PowerShell commands only
- Version controlled Template Spec
- Complete web infrastructure with database connectivity
- Ready for application deployment

## Resources

- YouTube Tutorial: [CARML Template Spec Guide](https://youtu.be/NtZFOm0F9s0?feature=shared)
- [Azure PowerShell Documentation](https://docs.microsoft.com/powershell/azure/)
- [CARML Library](https://github.com/Azure/ResourceModules)
