terraform {
  required_version = ">= 1.5"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.44" }
    kubernetes = { source = "hashicorp/kubernetes", version = "~> 2.30" }
    helm = { source = "hashicorp/helm", version = "~> 2.17" }
  }
}
provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
provider "kubernetes" {
  host = azurerm_kubernetes_cluster.main.kube_config[0].host
  client_certificate = base64decode(azurerm_kubernetes_cluster.main.kube_config[0].client_certificate)
  client_key = base64decode(azurerm_kubernetes_cluster.main.kube_config[0].client_key)
  cluster_ca_certificate = base64decode(azurerm_kubernetes_cluster.main.kube_config[0].cluster_ca_certificate)
}
provider "helm" {
  kubernetes {
    host = azurerm_kubernetes_cluster.main.kube_config[0].host
    client_certificate = base64decode(azurerm_kubernetes_cluster.main.kube_config[0].client_certificate)
    client_key = base64decode(azurerm_kubernetes_cluster.main.kube_config[0].client_key)
    cluster_ca_certificate = base64decode(azurerm_kubernetes_cluster.main.kube_config[0].cluster_ca_certificate)
  }
}
resource "azurerm_resource_group" "main" {
  name = "${var.aks_cluster_name}-rg"
  location = var.azure_region
}
resource "azurerm_virtual_network" "main" {
  name = "${var.aks_cluster_name}-vnet"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space = ["10.0.0.0/16"]
}
resource "azurerm_subnet" "nodes" {
  name = "nodes"
  resource_group_name = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes = ["10.0.0.0/20"]
}
resource "azurerm_user_assigned_identity" "aks" {
  name = "${var.aks_cluster_name}-identity"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}
resource "azurerm_role_assignment" "network" {
  scope = azurerm_virtual_network.main.id
  role_definition_name = "Network Contributor"
  principal_id = azurerm_user_assigned_identity.aks.principal_id
}
resource "azurerm_kubernetes_cluster" "main" {
  name = var.aks_cluster_name
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix = var.aks_cluster_name
  sku_tier = "Standard"
  kubernetes_version = var.kubernetes_version
  oidc_issuer_enabled = true
  workload_identity_enabled = true
  api_server_access_profile {
    authorized_ip_ranges = concat(var.api_allowed_cidrs, ["${azurerm_public_ip.bastion.ip_address}/32"])
  }
  identity {
    type = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }
  default_node_pool {
    name = "system"
    vm_size = var.system_vm_size
    vnet_subnet_id = azurerm_subnet.nodes.id
    auto_scaling_enabled = var.enable_cluster_autoscaler
    min_count = var.enable_cluster_autoscaler ? var.system_min : null
    max_count = var.enable_cluster_autoscaler ? var.system_max : null
    node_count = var.system_min
    node_labels = { workload = "system" }
    os_disk_size_gb = 64
  }
  network_profile {
    network_plugin = "azure"
    network_plugin_mode = "overlay"
    pod_cidr = "10.244.0.0/16"
    service_cidr = "10.96.0.0/16"
    dns_service_ip = "10.96.0.10"
    load_balancer_sku = "standard"
    outbound_type = "loadBalancer"
  }
  lifecycle {
    ignore_changes = [default_node_pool[0].node_count]
  }
  depends_on = [azurerm_role_assignment.network]
}
resource "azurerm_kubernetes_cluster_node_pool" "boomi" {
  name = "boomi"
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  vm_size = var.boomi_vm_size
  vnet_subnet_id = azurerm_subnet.nodes.id
  auto_scaling_enabled = var.enable_cluster_autoscaler
  min_count = var.enable_cluster_autoscaler ? var.boomi_min : null
  max_count = var.enable_cluster_autoscaler ? var.boomi_max : null
  node_count = var.boomi_min
  node_labels = { workload = "boomi-cloud" }
  os_disk_size_gb = 100
  # No taint until Boomi-generated worker tolerations are verified.
  lifecycle {
    ignore_changes = [node_count]
  }
}
output "kubectl_command" {
  value = "az aks get-credentials --resource-group ${azurerm_resource_group.main.name} --name ${azurerm_kubernetes_cluster.main.name}"
}
