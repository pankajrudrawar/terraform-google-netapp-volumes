# terraform-google-netapp-volumes

Terraform module for Google Cloud NetApp Volumes: storage pools and volumes with NFS export policies, snapshot schedules and auto-tiering.

[![Validate](https://github.com/pankajrudrawar/terraform-google-netapp-volumes/actions/workflows/validate.yml/badge.svg)](https://github.com/pankajrudrawar/terraform-google-netapp-volumes/actions/workflows/validate.yml)
[![Terraform Registry](https://img.shields.io/badge/registry-pankajrudrawar%2Fnetapp--volumes%2Fgoogle-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/modules/pankajrudrawar/netapp-volumes/google)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
![Terraform](https://img.shields.io/badge/terraform-%E2%89%A5%201.5.7-7B42BC?logo=terraform&logoColor=white)
![Google Cloud](https://img.shields.io/badge/Google_Cloud-module-4285F4)

## Features

- Storage pools and volumes defined as maps, keyed by name
- Standard, Premium, Extreme and Flex service levels
- NFSv3 and NFSv4 export policy rules, up to five per volume
- Snapshot policy with hourly, daily, weekly and monthly schedules
- Auto-tiering on pools and per-volume tiering policy
- Active Directory and customer-managed key policies attached by resource name
- Plan-time checks for tiering, SMB and Flex-only settings

## Usage

```hcl
module "netapp_volumes" {
  source  = "pankajrudrawar/netapp-volumes/google"
  version = "~> 0.1"

  project_id = var.project_id
  location   = var.region
  network    = google_compute_network.example.id

  pools = {
    premium = {
      service_level = "PREMIUM"
      capacity_gib  = 2048
    }
  }

  volumes = {
    data01 = {
      pool_key     = "premium"
      capacity_gib = 1024
      protocols    = ["NFSV3"]

      export_policy_rules = [
        {
          allowed_clients = "10.0.0.0/8"
          access_type     = "READ_WRITE"
        }
      ]

      snapshot_policy = {
        daily = {
          snapshots_to_keep = 7
          hour              = 2
        }
      }
    }
  }

  labels = {
    environment = "example"
    managed-by  = "terraform"
  }

  depends_on = [
    google_service_networking_connection.netapp,
    google_compute_network_peering_routes_config.netapp,
  ]
}
```

A complete, runnable configuration is in [`examples/basic`](examples/basic).

## Notes

- The VPC needs a private services access connection to `netapp.servicenetworking.goog`. The example builds one, and `terraform-google-vpc-network` can create it for you.
- The NetApp Volumes API (`netapp.googleapis.com`) must be enabled in the project. The example enables it.
- Active Directory and KMS policies are separate resources. Create them first and pass their full resource names to the pool.
- Valid capacities and minimum sizes depend on the service level. See the NetApp Volumes documentation.
- Auto-tiering can be switched on for a pool after creation but cannot be switched off again.

## Module reference

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.5.7 |
| google | >= 6.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| create | Controls whether any resources are created by this module | `bool` | `true` | no |
| project_id | Project that owns the pools and volumes. Uses the provider project when null | `string` | `null` | no |
| location | Region for the pools and volumes, for example `us-central1`. Zonal Flex pools take a zone name instead | `string` | n/a | yes |
| network | VPC network the pools attach to, in the form `projects/P/global/networks/N`. The network needs a private services access connection to `netapp.servicenetworking.goog` | `string` | n/a | yes |
| pools | Map of storage pools keyed by pool name. `service_level` is STANDARD, PREMIUM, EXTREME or FLEX. `active_directory` and `kms_config` take the full resource names of policies in the same location | `map(object)` | `{}` | no |
| volumes | Map of volumes keyed by volume name. `pool_key` must match a key in `pools`. `share_name` defaults to the volume name. `protocols` is one of NFSV3, NFSV4, SMB or a combination the service allows | `map(object)` | `{}` | no |
| labels | Labels applied to all pools and volumes | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| pool_ids | Map of storage pool IDs keyed by pool name |
| volume_ids | Map of volume IDs keyed by volume name |
| volume_mount_paths | Map of mount paths keyed by volume name. Each value lists the `IP:/path` export for every protocol |
| volume_mount_instructions | Map of the service's mount instructions keyed by volume name |
<!-- END_TF_DOCS -->

## Contributing

Issues and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first, and ask questions in [Discussions](https://github.com/pankajrudrawar/terraform-google-netapp-volumes/discussions). Run `pre-commit run -a` before opening a pull request. It formats the code, validates it, runs TFLint and refreshes the reference tables above with terraform-docs.

Security problems should be reported privately. See [SECURITY.md](SECURITY.md).

## License

Apache 2.0. See [LICENSE](LICENSE).
