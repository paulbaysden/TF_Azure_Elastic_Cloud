resource "kubernetes_storage_class" "runtime" {
  metadata { name = "azurefile-nfs" }
  storage_provisioner = "file.csi.azure.com"
  reclaim_policy = "Retain"
  volume_binding_mode = "Immediate"
  allow_volume_expansion = true
  parameters = {
    skuName = "Premium_LRS"
    protocol = "nfs"
    networkEndpointType = "privateEndpoint"
  }
}
resource "kubernetes_persistent_volume_claim" "runtime" {
  metadata {
    name = "runtime-claim"
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }
  spec {
    access_modes = ["ReadWriteMany"]
    storage_class_name = kubernetes_storage_class.runtime.metadata[0].name
    resources {
      requests = { storage = var.runtime_storage_size }
    }
  }
  wait_until_bound = false
}
