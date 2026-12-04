output "pool_ids" {
  description = "Map of storage pool IDs keyed by pool name"
  value       = { for k, v in google_netapp_storage_pool.this : k => v.id }
}

output "volume_ids" {
  description = "Map of volume IDs keyed by volume name"
  value       = { for k, v in google_netapp_volume.this : k => v.id }
}

output "volume_mount_paths" {
  description = "Map of mount paths keyed by volume name. Each value lists the `IP:/path` export for every protocol"
  value = {
    for k, v in google_netapp_volume.this : k => [for m in v.mount_options : m.export_full]
  }
}

output "volume_mount_instructions" {
  description = "Map of the service's mount instructions keyed by volume name"
  value = {
    for k, v in google_netapp_volume.this : k => [for m in v.mount_options : m.instructions]
  }
}
