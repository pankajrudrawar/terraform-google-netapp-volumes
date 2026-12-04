################################################################################
# Storage pools
################################################################################

resource "google_netapp_storage_pool" "this" {
  for_each = var.create ? var.pools : {}

  name          = each.key
  project       = var.project_id
  location      = var.location
  service_level = each.value.service_level
  capacity_gib  = tostring(each.value.capacity_gib)
  network       = var.network
  description   = each.value.description

  allow_auto_tiering = each.value.allow_auto_tiering
  ldap_enabled       = each.value.ldap_enabled
  active_directory   = each.value.active_directory
  kms_config         = each.value.kms_config
  zone               = each.value.zone
  replica_zone       = each.value.replica_zone

  labels = merge(var.labels, each.value.labels)

  lifecycle {
    precondition {
      condition     = !each.value.allow_auto_tiering || contains(["PREMIUM", "EXTREME", "FLEX"], each.value.service_level)
      error_message = "Auto-tiering is not available on the STANDARD service level. Use PREMIUM, EXTREME or FLEX, or set allow_auto_tiering to false."
    }

    precondition {
      condition     = (each.value.zone == null && each.value.replica_zone == null) || each.value.service_level == "FLEX"
      error_message = "zone and replica_zone only apply to FLEX pools."
    }
  }
}

################################################################################
# Volumes
################################################################################

resource "google_netapp_volume" "this" {
  for_each = var.create ? var.volumes : {}

  name         = each.key
  project      = var.project_id
  location     = var.location
  capacity_gib = tostring(each.value.capacity_gib)
  share_name   = coalesce(each.value.share_name, each.key)
  storage_pool = google_netapp_storage_pool.this[each.value.pool_key].name
  protocols    = each.value.protocols
  description  = each.value.description

  unix_permissions   = each.value.unix_permissions
  security_style     = each.value.security_style
  snapshot_directory = each.value.snapshot_directory
  snap_reserve       = each.value.snap_reserve
  restricted_actions = each.value.restricted_actions
  deletion_policy    = each.value.deletion_policy

  labels = merge(var.labels, each.value.labels)

  dynamic "export_policy" {
    for_each = length(each.value.export_policy_rules) > 0 ? [each.value.export_policy_rules] : []

    content {
      dynamic "rules" {
        for_each = export_policy.value

        content {
          allowed_clients = rules.value.allowed_clients
          access_type     = rules.value.access_type
          nfsv3           = rules.value.nfsv3
          nfsv4           = rules.value.nfsv4
          has_root_access = tostring(rules.value.has_root_access)
        }
      }
    }
  }

  dynamic "snapshot_policy" {
    for_each = each.value.snapshot_policy != null ? [each.value.snapshot_policy] : []

    content {
      enabled = snapshot_policy.value.enabled

      dynamic "hourly_schedule" {
        for_each = snapshot_policy.value.hourly != null ? [snapshot_policy.value.hourly] : []

        content {
          snapshots_to_keep = hourly_schedule.value.snapshots_to_keep
          minute            = hourly_schedule.value.minute
        }
      }

      dynamic "daily_schedule" {
        for_each = snapshot_policy.value.daily != null ? [snapshot_policy.value.daily] : []

        content {
          snapshots_to_keep = daily_schedule.value.snapshots_to_keep
          hour              = daily_schedule.value.hour
          minute            = daily_schedule.value.minute
        }
      }

      dynamic "weekly_schedule" {
        for_each = snapshot_policy.value.weekly != null ? [snapshot_policy.value.weekly] : []

        content {
          snapshots_to_keep = weekly_schedule.value.snapshots_to_keep
          day               = weekly_schedule.value.day
          hour              = weekly_schedule.value.hour
          minute            = weekly_schedule.value.minute
        }
      }

      dynamic "monthly_schedule" {
        for_each = snapshot_policy.value.monthly != null ? [snapshot_policy.value.monthly] : []

        content {
          snapshots_to_keep = monthly_schedule.value.snapshots_to_keep
          days_of_month     = monthly_schedule.value.days_of_month
          hour              = monthly_schedule.value.hour
          minute            = monthly_schedule.value.minute
        }
      }
    }
  }

  dynamic "tiering_policy" {
    for_each = each.value.tiering_policy != null ? [each.value.tiering_policy] : []

    content {
      tier_action            = tiering_policy.value.tier_action
      cooling_threshold_days = tiering_policy.value.cooling_threshold_days
    }
  }

  lifecycle {
    precondition {
      condition     = contains(keys(var.pools), each.value.pool_key)
      error_message = "pool_key must match a key in the pools variable."
    }

    precondition {
      condition     = each.value.tiering_policy == null || try(var.pools[each.value.pool_key].allow_auto_tiering, false)
      error_message = "A volume tiering_policy needs a pool with allow_auto_tiering = true."
    }

    precondition {
      condition     = !contains(each.value.protocols, "SMB") || try(var.pools[each.value.pool_key].active_directory, null) != null
      error_message = "SMB volumes need a pool with active_directory set."
    }
  }
}
