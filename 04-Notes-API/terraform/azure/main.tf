terraform {
  backend "azurerm" {
    resource_group_name  = "rg-notes-indu"
    storage_account_name = "indutfstate2026"
    container_name       = "tfstate"
    key                  = "azure-notes-api.tfstate"
    use_azuread_auth     = true
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "a051ded3-2194-41cb-be1d-93038733b55b"
}

# 1. Existing Resource Group
resource "azurerm_resource_group" "main" {
  name     = "rg-notes-indu"
  location = "eastasia"
}

# 2. Existing Azure Container Registry
resource "azurerm_container_registry" "acr" {
  name                = "notesacr2350"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = true
}

# 3. Existing Container Apps Environment
resource "azurerm_container_app_environment" "env" {
  name                = "notes-env"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

# 4. Existing Notes API Container App
resource "azurerm_container_app" "app" {
  name                         = "notes-api"
  resource_group_name          = azurerm_resource_group.main.name
  container_app_environment_id = azurerm_container_app_environment.env.id
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  secret {
    name = "notesacr2350azurecrio-notesacr2350"
  }

  registry {
    server               = "notesacr2350.azurecr.io"
    username             = "notesacr2350"
    password_secret_name = "notesacr2350azurecrio-notesacr2350"
  }

  ingress {
    transport        = "http"
    external_enabled = true
    target_port      = 5000

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  template {
    min_replicas = 3
    max_replicas = 3

    container {
      name   = "notes-api"
      image  = "notesacr2350.azurecr.io/notes-api:aa5bad359c682c9f271e01504dbecbf6d8cb9689"
      cpu    = 0.25
      memory = "0.5Gi"
    }
  }

  lifecycle {
    ignore_changes = [
      secret,
      template[0].cooldown_period_in_seconds,
      template[0].polling_interval_in_seconds
    ]
  }
}
