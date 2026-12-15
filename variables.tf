variable "boomi_install_token" {
  description = "Boomi install token (from Cloud Management > Install Cloud Molecule)"
  type        = string
  sensitive   = true
  validation {
    condition     = length(var.boomi_install_token) > 0
    error_message = "Boomi install token is required."
  }
}

variable "boomi_cloud_name" {
  description = "Name of the Boomi Cloud in the platform"
  type        = string
  default     = "ElasticCloud"
}

variable "boomi_atom_name" {
  description = "Atom name for the cloud molecule"
  type        = string
  default     = "ElasticCloud"
}

variable "boomi_runtime_cloud_image_tag" {
  description = "Docker image tag for Boomi runtime cloud"
  type        = string
  default     = "5.1.1"
}

variable "boomi_runtime_cloud_replicas" {
  description = "Number of runtime cloud pod replicas"
  type        = number
  default     = 3
  validation {
    condition     = var.boomi_runtime_cloud_replicas >= 1
    error_message = "Runtime cloud replicas must be at least 1."
  }
}

variable "boomi_elastic_controller_image_tag" {
  description = "Docker image tag for Boomi elastic controller"
  type        = string
  default     = "0.1.32"
}

variable "boomi_elastic_controller_replicas" {
  description = "Number of elastic controller pod replicas"
  type        = number
  default     = 1
  validation {
    condition     = var.boomi_elastic_controller_replicas >= 1
    error_message = "Elastic controller replicas must be at least 1."
  }
}

# ============================================================================
# BOOMI WORKER CONFIGURATION
# ============================================================================

variable "boomi_max_workers" {
  description = "Maximum number of worker pods per attachment"
  type        = number
  default     = 10
}

variable "boomi_min_workers" {
  description = "Minimum number of worker pods per attachment (0 = scale to zero)"
  type        = number
  default     = 1
}

variable "boomi_max_running_executions" {
  description = "Maximum running executions per worker pod"
  type        = number
  default     = 10
}

variable "boomi_elastic_scaling_threshold" {
  description = "Percentage of max executions to trigger scaling (0-100)"
  type        = number
  default     = 80
  validation {
    condition     = var.boomi_elastic_scaling_threshold > 0 && var.boomi_elastic_scaling_threshold <= 100
    error_message = "Elastic scaling threshold must be between 1 and 100."
  }
}

variable "boomi_runner_cpu_request" {
  description = "CPU request for forked execution runner pods"
  type        = string
  default     = "500m"
}

variable "boomi_runner_memory_request" {
  description = "Memory request for forked execution runner pods"
  type        = string
  default     = "512Mi"
}

variable "boomi_worker_cpu_request" {
  description = "CPU request for worker pods"
  type        = string
  default     = "1000m"
}

variable "boomi_worker_memory_request" {
  description = "Memory request for worker pods"
  type        = string
  default     = "700Mi"
}

# ============================================================================
# KUBERNETES NAMESPACE VARIABLES
# ============================================================================

variable "boomi_namespace" {
  description = "Kubernetes namespace for Boomi components"
  type        = string
  default     = "boomi"
}

variable "keda_namespace" {
  description = "Kubernetes namespace for KEDA"
  type        = string
  default     = "keda"
}

variable "monitoring_namespace" {
  description = "Kubernetes namespace for monitoring components"
  type        = string
  default     = "monitoring"
}

# ============================================================================
# STORAGE VARIABLES
# ============================================================================



# ============================================================================
# HELM CHART VARIABLES
# ============================================================================

variable "helm_keda_version" {
  description = "Helm chart version for KEDA"
  type        = string
  default     = "2.13.0"
}

variable "helm_boomi_runtime_cloud_version" {
  description = "Helm chart version for Boomi runtime cloud"
  type        = string
  default     = "0.1.0"
}

variable "helm_boomi_elastic_controller_version" {
  description = "Helm chart version for Boomi elastic controller"
  type        = string
  default     = "0.1.0"
}

variable "helm_prometheus_version" {
  description = "Helm chart version for kube-prometheus-stack"
  type        = string
  default     = "54.0.0"
}

# ============================================================================
# MONITORING VARIABLES
# ============================================================================

variable "enable_monitoring" {
  description = "Enable Prometheus and Grafana monitoring stack"
  type        = bool
  default     = false
}

variable "prometheus_retention_days" {
  description = "Number of days to retain Prometheus metrics"
  type        = number
  default     = 15
}

variable "grafana_admin_password" {
  description = "Grafana admin password"
  type        = string
  sensitive   = true
  default     = null
}

# ============================================================================
# CLUSTER AUTOSCALER VARIABLES
# ============================================================================

variable "enable_cluster_autoscaler" {
  description = "Enable Cluster Autoscaler for automatic node scaling"
  type        = bool
  default     = true
}


variable "subscription_id" { type = string }
variable "azure_region" {
  type = string
  default = "eastus2"
}
variable "aks_cluster_name" {
  type = string
  default = "boomi-elastic-aks"
}
variable "environment" {
  type = string
  default = "dev"
}
variable "kubernetes_version" {
  type = string
  default = null
}
variable "api_allowed_cidrs" {
  type = list(string)
  validation {
    condition = length(var.api_allowed_cidrs) > 0 && !contains(var.api_allowed_cidrs, "0.0.0.0/0")
    error_message = "Supply trusted administrator public CIDRs."
  }
}
variable "system_vm_size" {
  type = string
  default = "Standard_D4s_v5"
}
variable "boomi_vm_size" {
  type = string
  default = "Standard_D4s_v5"
}
variable "system_min" {
  type = number
  default = 2
}
variable "system_max" {
  type = number
  default = 4
}
variable "boomi_min" {
  type = number
  default = 3
}
variable "boomi_max" {
  type = number
  default = 6
}

variable "netapp_subnet_cidr" {
  type = string
  default = "10.0.32.0/24"
}
variable "netapp_service_level" {
  type = string
  default = "Standard"
  validation {
    condition = contains(["Standard", "Premium", "Ultra"], var.netapp_service_level)
    error_message = "Choose Standard, Premium or Ultra."
  }
}
variable "netapp_pool_size_tb" {
  type = number
  default = 4
}
variable "netapp_volume_size_gib" {
  type = number
  default = 100
  validation {
    condition = var.netapp_volume_size_gib >= 100
    error_message = "Use at least 100 GiB for the runtime volume."
  }
}
variable "netapp_root_access_enabled" {
  type = bool
  default = false
}

variable "bastion_ssh_public_key" {
  description = "OpenSSH public key only; never supply a private key."
  type = string
}
variable "bastion_vm_size" {
  type = string
  default = "Standard_B2s"
}
