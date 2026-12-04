variable "create" {
  description = "Controls whether any resources are created by this module"
  type        = bool
  default     = true
}

variable "project_id" {
  description = "Project that owns the pools and volumes. Uses the provider project when null"
  type        = string
  default     = null
}

variable "location" {
  description = "Region for the pools and volumes, for example `us-central1`. Zonal Flex pools take a zone name instead"
  type        = string
}

variable "network" {
  description = "VPC network the pools attach to, in the form `projects/P/global/networks/N`. The network needs a private services access connection to `netapp.servicenetworking.goog`"
  type        = string
}

variable "pools" {
  description = "Map of storage pools keyed by pool name. `service_level` is STANDARD, PREMIUM, EXTREME or FLEX. `active_directory` and `kms_config` take the full resource names of policies in the same location"
  type = map(object({
    service_level      = string
    capacity_gib       = number
    description        = optional(string)
    allow_auto_tiering = optional(bool, false)
    ldap_enabled       = optional(bool)
    active_directory   = optional(string)
    kms_config         = optional(string)
    zone               = optional(string)
    replica_zone       = optional(string)
    labels             = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for p in values(var.pools) : contains(["STANDARD", "PREMIUM", "EXTREME", "FLEX"], p.service_level)])
    error_message = "Each pool service_level must be STANDARD, PREMIUM, EXTREME or FLEX."
  }
}

variable "volumes" {
  description = "Map of volumes keyed by volume name. `pool_key` must match a key in `pools`. `share_name` defaults to the volume name. `protocols` is one of NFSV3, NFSV4, SMB or a combination the service allows"
  type = map(object({
    pool_key           = string
    capacity_gib       = number
    share_name         = optional(string)
    protocols          = optional(list(string), ["NFSV3"])
    description        = optional(string)
    unix_permissions   = optional(string)
    security_style     = optional(string)
    snapshot_directory = optional(bool, true)
    snap_reserve       = optional(number)
    restricted_actions = optional(list(string), [])
    deletion_policy    = optional(string)
    labels             = optional(map(string), {})

    export_policy_rules = optional(list(object({
      allowed_clients = string
      access_type     = optional(string, "READ_WRITE")
      nfsv3           = optional(bool, true)
      nfsv4           = optional(bool, false)
      has_root_access = optional(bool, false)
    })), [])

    snapshot_policy = optional(object({
      enabled = optional(bool, true)
      hourly = optional(object({
        snapshots_to_keep = number
        minute            = optional(number, 0)
      }))
      daily = optional(object({
        snapshots_to_keep = number
        hour              = optional(number, 0)
        minute            = optional(number, 0)
      }))
      weekly = optional(object({
        snapshots_to_keep = number
        day               = optional(string, "Sunday")
        hour              = optional(number, 0)
        minute            = optional(number, 0)
      }))
      monthly = optional(object({
        snapshots_to_keep = number
        days_of_month     = optional(string, "1")
        hour              = optional(number, 0)
        minute            = optional(number, 0)
      }))
    }))

    tiering_policy = optional(object({
      tier_action            = optional(string, "ENABLED")
      cooling_threshold_days = optional(number, 31)
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for v in values(var.volumes) : length(v.export_policy_rules) <= 5])
    error_message = "A volume can have at most 5 export policy rules."
  }
}

variable "labels" {
  description = "Labels applied to all pools and volumes"
  type        = map(string)
  default     = {}
}
