resource "azurerm_subnet" "netapp" {
  name = "netapp"
  resource_group_name = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes = [var.netapp_subnet_cidr]
  delegation {
    name = "netapp"
    service_delegation {
      name = "Microsoft.Netapp/volumes"
      actions = ["Microsoft.Network/networkinterfaces/*", "Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}
resource "azurerm_netapp_account" "runtime" {
  name = "${var.aks_cluster_name}-anf"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}
resource "azurerm_netapp_pool" "runtime" {
  name = "runtime-pool"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  account_name = azurerm_netapp_account.runtime.name
  service_level = var.netapp_service_level
  size_in_tb = var.netapp_pool_size_tb
}
resource "azurerm_netapp_volume" "runtime" {
  name = "runtime"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  account_name = azurerm_netapp_account.runtime.name
  pool_name = azurerm_netapp_pool.runtime.name
  volume_path = "boomi-runtime"
  service_level = var.netapp_service_level
  subnet_id = azurerm_subnet.netapp.id
  protocols = ["NFSv4.1"]
  storage_quota_in_gb = var.netapp_volume_size_gib
  export_policy_rule {
    rule_index = 1
    allowed_clients = concat(azurerm_subnet.nodes.address_prefixes, azurerm_subnet.bastion.address_prefixes)
    protocol = ["NFSv4.1"]
    unix_read_write = true
    root_access_enabled = var.netapp_root_access_enabled
  }
  lifecycle {
    prevent_destroy = true
  }
}
resource "kubernetes_persistent_volume" "runtime" {
  metadata { name = "boomi-netapp-runtime" }
  spec {
    capacity = { storage = "${var.netapp_volume_size_gib}Gi" }
    access_modes = ["ReadWriteMany"]
    persistent_volume_reclaim_policy = "Retain"
    storage_class_name = ""
    mount_options = ["nfsvers=4.1", "hard"]
    persistent_volume_source {
      nfs {
        server = azurerm_netapp_volume.runtime.mount_ip_addresses[0]
        path = "/${azurerm_netapp_volume.runtime.volume_path}"
      }
    }
    claim_ref {
      name = "runtime-claim"
      namespace = kubernetes_namespace.boomi.metadata[0].name
    }
  }
}
resource "kubernetes_persistent_volume_claim" "runtime" {
  metadata {
    name = "runtime-claim"
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }
  spec {
    access_modes = ["ReadWriteMany"]
    storage_class_name = ""
    volume_name = kubernetes_persistent_volume.runtime.metadata[0].name
    resources {
      requests = { storage = "${var.netapp_volume_size_gib}Gi" }
    }
  }
  wait_until_bound = true
}
