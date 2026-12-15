# ============================================================================
# KUBERNETES NAMESPACES
# ============================================================================

resource "kubernetes_namespace" "boomi" {
  metadata {
    name = var.boomi_namespace
    labels = {
      "app.kubernetes.io/name"       = "boomi"
      "app.kubernetes.io/part-of"    = "boomi-elastic"
      "kubernetes.io/metadata.name"  = var.boomi_namespace
    }
  }

  depends_on = [azurerm_kubernetes_cluster.main]
}

resource "kubernetes_namespace" "keda" {
  metadata {
    name = var.keda_namespace
    labels = {
      "app.kubernetes.io/name"       = "keda"
      "app.kubernetes.io/part-of"    = "boomi-elastic"
      "kubernetes.io/metadata.name"  = var.keda_namespace
    }
  }

  depends_on = [azurerm_kubernetes_cluster.main]
}

resource "kubernetes_namespace" "monitoring" {
  count = var.enable_monitoring ? 1 : 0
  metadata {
    name = var.monitoring_namespace
    labels = {
      "app.kubernetes.io/name"       = "monitoring"
      "app.kubernetes.io/part-of"    = "boomi-elastic"
      "kubernetes.io/metadata.name"  = var.monitoring_namespace
    }
  }

  depends_on = [azurerm_kubernetes_cluster.main]
}

# ============================================================================
# SERVICE ACCOUNTS 
# ============================================================================

# Boomi Workload Service Account
resource "kubernetes_service_account" "boomi_workload" {
  metadata {
    name      = "boomi-workload-sa"
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }

  depends_on = [kubernetes_namespace.boomi]
}

# KEDA Service Account 
resource "kubernetes_service_account" "keda" {
  metadata {
    name      = "keda-operator"
    namespace = kubernetes_namespace.keda.metadata[0].name
  }

  depends_on = [kubernetes_namespace.keda]
}

# ============================================================================
# RBAC - CLUSTER ROLES
# ============================================================================

# Allow Boomi workloads to read pods and service metadata
resource "kubernetes_cluster_role" "boomi_workload" {
  metadata {
    name = "boomi-workload"
  }

  rule {
    api_groups = [""]
    resources  = ["pods", "services", "configmaps"]
    verbs      = ["get", "list", "watch"]
  }

  rule {
    api_groups = [""]
    resources  = ["pods/logs"]
    verbs      = ["get"]
  }

  depends_on = [kubernetes_namespace.boomi]
}

# Cluster role for reading metrics (for monitoring/scaling)
resource "kubernetes_cluster_role" "metrics_reader" {
  metadata {
    name = "metrics-reader"
  }

  rule {
    api_groups = ["metrics.k8s.io"]
    resources  = ["pods", "nodes"]
    verbs      = ["get", "list"]
  }
}

# ============================================================================
# RBAC - CLUSTER ROLE BINDINGS
# ============================================================================

resource "kubernetes_cluster_role_binding" "boomi_workload" {
  metadata {
    name = "boomi-workload"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role.boomi_workload.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.boomi_workload.metadata[0].name
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }

  depends_on = [kubernetes_cluster_role.boomi_workload]
}

# ============================================================================
# RBAC - ROLE (Namespace-scoped)
# ============================================================================

# Boomi namespace role for managing resources within the namespace
resource "kubernetes_role" "boomi_manager" {
  metadata {
    name      = "boomi-manager"
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }

  rule {
    api_groups = [""]
    resources  = ["pods", "pods/logs", "pods/exec", "pods/attach"]
    verbs      = ["get", "list", "watch", "create", "update", "patch", "delete"]
  }

  rule {
    api_groups = [""]
    resources  = ["services"]
    verbs      = ["get", "list", "watch", "create", "update", "patch"]
  }

  rule {
    api_groups = ["batch"]
    resources  = ["jobs"]
    verbs      = ["get", "list", "watch", "create", "delete"]
  }

  rule {
    api_groups = ["apps"]
    resources  = ["deployments", "statefulsets"]
    verbs      = ["get", "list", "watch", "update", "patch"]
  }

  rule {
    api_groups = ["autoscaling"]
    resources  = ["horizontalpodautoscalers"]
    verbs      = ["get", "list", "watch"]
  }

  depends_on = [kubernetes_namespace.boomi]
}

# ============================================================================
# RBAC - ROLE BINDINGS (Namespace-scoped)
# ============================================================================

resource "kubernetes_role_binding" "boomi_manager" {
  metadata {
    name      = "boomi-manager"
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role.boomi_manager.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.boomi_workload.metadata[0].name
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }

  depends_on = [kubernetes_role.boomi_manager]
}

# ============================================================================
# NETWORK POLICIES (Optional - for network segmentation)
# ============================================================================

# Allow traffic within Boomi namespace
resource "kubernetes_config_map" "boomi_config" {
  metadata {
    name      = "boomi-config"
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }

  data = {
    "atom-name"                  = var.boomi_atom_name
    "cloud-name"                 = var.boomi_cloud_name
    "max-workers"                = var.boomi_max_workers
    "min-workers"                = var.boomi_min_workers
    "max-running-executions"     = var.boomi_max_running_executions
    "elastic-scaling-threshold"  = var.boomi_elastic_scaling_threshold
  }

  depends_on = [kubernetes_namespace.boomi]
}

# ============================================================================
# SECRETS
# ============================================================================

# Boomi install token secret (should be rotated regularly)
resource "kubernetes_secret" "boomi_install_token" {
  metadata {
    name      = "runtime-token"
    namespace = kubernetes_namespace.boomi.metadata[0].name
  }

  type = "Opaque"

  data = {
    token = var.boomi_install_token
  }

  depends_on = [kubernetes_namespace.boomi]
}

# ============================================================================
# OUTPUTS
# ============================================================================
