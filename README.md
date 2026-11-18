# gcp-docker-host <a href="https://miquido.com"><img align="right" src="https://cdn.miquido.dev/miquido-logo.png" width="150" /></a>

Terraform module that runs a Docker host on a Google Compute Engine VM: Traefik, an OIDC-authenticated
docker-compose-runner and optionally a registry, built on
[`terraform-docker-host`](https://github.com/miquido/terraform-docker-host) (cloud-init rendering). Same idea as
`aws-docker-host`, `azure-docker-host`, `scaleway-docker-host` and the Proxmox wrapper.

Needs `terraform-docker-host` **v2.2.2 or newer**.

## What it creates

| Part | Resource |
|---|---|
| VM | Ubuntu 24.04 `google_compute_instance`, SSH keys through metadata (OS Login off), shielded VM |
| Data disk | `google_compute_disk` (the EBS equivalent) at `/dev/disk/by-id/google-data`, mounted on `/mnt/data`. A separate resource: it survives the VM |
| Network | Static external IP, firewall rules (22 from `ssh_ip_range`, 80, 443, 5432 optional) |
| Certificates | Traefik DNS-01 with the `gcloud` provider through the **VM's service account** (no key on the host) |
| WAL-G | GCS bucket with a lifecycle rule. WAL-G authenticates through the VM's service account (Application Default Credentials), no key in `walg.env` |
| Logs | Docker `gcplogs` log driver: container stdout/stderr go to Cloud Logging (`enable_cloud_logging`, default on). `docker logs` keeps working |
| Snapshots | Snapshot schedule (resource policy) for the data disk (`enable_disk_snapshots`, 14 days, 23:45 UTC) |

See `examples/complete` for a working setup (VPC, subnetwork and the module; it uses an existing Cloud DNS zone).

## Things to know

- **DNS delegation.** The module needs a Cloud DNS zone that contains `domain` (it is looked up by `dns_zone_name`, not
  created, so a long-lived zone survives destroying the host). Delegate it once (NS records at the parent). Before you
  delete the zone, **delete the NS records at the parent first**: an NS record that points at a deleted zone can be taken
  over by anyone who creates a zone with the same name.
- **CAA.** Traefik gets its certificates from Let's Encrypt. If the parent zone has CAA records, they must allow
  `letsencrypt.org` (CAA is inherited by subdomains unless the zone sets its own).
- **Credentials without keys.** Traefik (lego) and WAL-G reach Cloud DNS and GCS through the metadata server of the VM.
  `pitr-restore` copies only `WALG_*`, `AWS_*` and `AZURE_*` variables into its helper containers; that is enough here
  because no credentials file is involved (the helper containers reach the metadata server as well).
- **Logs in Cloud Logging.** Containers started after boot log through the `gcplogs` driver (set in `/etc/docker/daemon.json`
  by cloud-init). In Logs Explorer filter `resource.type="gce_instance"` and `logName:"gcplogs-docker-driver"`; the compose
  project and service are labels. The setting is applied by cloud-init only, so for an existing VM replace it
  (`-replace=...google_compute_instance.main`) or write `daemon.json` by hand and restart Docker.
- **Machine type.** `e2-small` (2 shared vCPU, 2 GB) runs a small stack; check the quota of the family in the region.
- **Restoring the data disk** from a snapshot: set `data_volume_snapshot` and run
  `tofu apply -replace=module.docker_host.google_compute_disk.data`.
- **Restoring the database** after losing the host: deploy the stack, then run `pitr-restore <project> marker:<name>` (see
  `terraform-docker-host`) **before** the new empty database has archived anything. Use `postgres-walg` images
  `18-61013`/`17-61013` or newer (`WALG_PREVENT_WAL_OVERWRITE=true`).
- `user-data` and the image are in `ignore_changes`: changing OIDC settings or the core module version does not touch a
  running VM. Replace it (`-replace=...google_compute_instance.main`) to apply them.
- The data disk and the WAL-G bucket are not deleted with the VM. The bucket needs `walg_bucket_force_destroy = true`
  to be destroyed while it still holds backups.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 6.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | ~> 3.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | 6.50.0 |
| <a name="provider_random"></a> [random](#provider\_random) | 3.9.1 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_docker_host"></a> [docker\_host](#module\_docker\_host) | git::https://github.com/miquido/terraform-docker-host.git | v2.2.2 |

## Resources

| Name | Type |
| ---- | ---- |
| [google_compute_address.main](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_address) | resource |
| [google_compute_disk.data](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_disk) | resource |
| [google_compute_disk_resource_policy_attachment.snapshots](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_disk_resource_policy_attachment) | resource |
| [google_compute_firewall.postgres](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.ssh](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.web](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_instance.main](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_instance) | resource |
| [google_compute_resource_policy.snapshots](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_resource_policy) | resource |
| [google_dns_managed_zone_iam_member.acme](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_managed_zone_iam_member) | resource |
| [google_dns_record_set.apex](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_record_set) | resource |
| [google_dns_record_set.wildcard](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_record_set) | resource |
| [google_project_iam_member.logging](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_service_account.main](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account) | resource |
| [google_storage_bucket.walg](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket) | resource |
| [google_storage_bucket_iam_member.walg_meta](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [google_storage_bucket_iam_member.walg_objects](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [random_password.registry](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/password) | resource |
| [random_string.bucket_suffix](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/string) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_acme_email"></a> [acme\_email](#input\_acme\_email) | Email for Let's Encrypt ACME registration. | `string` | n/a | yes |
| <a name="input_admin_username"></a> [admin\_username](#input\_admin\_username) | Login user on the VM. | `string` | `"ubuntu"` | no |
| <a name="input_create_apex_record"></a> [create\_apex\_record](#input\_create\_apex\_record) | Create the A record for the apex of domain. The wildcard record is always created. | `bool` | `true` | no |
| <a name="input_data_volume_size"></a> [data\_volume\_size](#input\_data\_volume\_size) | Data disk size in GB (mounted at /mnt/data). | `number` | `32` | no |
| <a name="input_data_volume_snapshot"></a> [data\_volume\_snapshot](#input\_data\_volume\_snapshot) | Snapshot (name or self link) to create the data disk from, e.g. to restore after losing the host. Only read when the disk is created (`tofu apply -replace=...google_compute_disk.data`); changing it on an existing disk does nothing. | `string` | `null` | no |
| <a name="input_data_volume_type"></a> [data\_volume\_type](#input\_data\_volume\_type) | Persistent disk type of the data disk (pd-standard, pd-balanced, pd-ssd). | `string` | `"pd-balanced"` | no |
| <a name="input_disk_snapshot_retention_days"></a> [disk\_snapshot\_retention\_days](#input\_disk\_snapshot\_retention\_days) | Number of days to keep the daily data disk snapshots. | `number` | `14` | no |
| <a name="input_disk_snapshot_time"></a> [disk\_snapshot\_time](#input\_disk\_snapshot\_time) | UTC start time (HH:MM, on the hour is not required) of the daily data disk snapshot. | `string` | `"23:45"` | no |
| <a name="input_dns_zone_name"></a> [dns\_zone\_name](#input\_dns\_zone\_name) | Name of the Cloud DNS managed zone that contains `domain` (the zone itself or a parent of it). The VM's service account gets DNS administration on it (for the ACME DNS-01 challenge). | `string` | n/a | yes |
| <a name="input_dns_zone_project"></a> [dns\_zone\_project](#input\_dns\_zone\_project) | Project of the Cloud DNS zone. Defaults to project\_id. | `string` | `null` | no |
| <a name="input_docker_compose_runner_image"></a> [docker\_compose\_runner\_image](#input\_docker\_compose\_runner\_image) | Docker image for the docker-compose-runner service. | `string` | `"ghcr.io/miquido/gitlab-docker-compose-host:v1.4.2"` | no |
| <a name="input_docker_prune_schedule"></a> [docker\_prune\_schedule](#input\_docker\_prune\_schedule) | Cron schedule for Docker image pruning via Ofelia. Empty string disables it. | `string` | `"0 3 * * *"` | no |
| <a name="input_domain"></a> [domain](#input\_domain) | Base domain (e.g. dmc.example.com). A wildcard certificate is issued for *.domain. | `string` | n/a | yes |
| <a name="input_enable_autoheal"></a> [enable\_autoheal](#input\_enable\_autoheal) | Restart containers Docker reports as unhealthy (only those labelled autoheal=true). | `bool` | `false` | no |
| <a name="input_enable_cloud_logging"></a> [enable\_cloud\_logging](#input\_enable\_cloud\_logging) | Ship every container's stdout/stderr to Cloud Logging with Docker's gcplogs log driver (the VM's service account gets roles/logging.logWriter). `docker logs` keeps working. Only applies to a new VM (user data is not re-applied to a running one). | `bool` | `true` | no |
| <a name="input_enable_disk_snapshots"></a> [enable\_disk\_snapshots](#input\_enable\_disk\_snapshots) | Take daily snapshots of the data disk with a snapshot schedule (resource policy). | `bool` | `true` | no |
| <a name="input_enable_registry"></a> [enable\_registry](#input\_enable\_registry) | Run a docker registry on the host (registry.<domain>) with generated basic-auth credentials. | `bool` | `true` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Used in resource names and labels. | `string` | n/a | yes |
| <a name="input_ip_allowlist"></a> [ip\_allowlist](#input\_ip\_allowlist) | CIDR range allowed to access the docker-compose-runner endpoint. | `string` | n/a | yes |
| <a name="input_labels"></a> [labels](#input\_labels) | Labels added to every resource that supports them. | `map(string)` | `{}` | no |
| <a name="input_machine_type"></a> [machine\_type](#input\_machine\_type) | Machine type. e2-small (2 shared vCPU, 2 GB) runs a small stack. | `string` | `"e2-small"` | no |
| <a name="input_network"></a> [network](#input\_network) | VPC network (self link or name) the firewall rules are created in. | `string` | n/a | yes |
| <a name="input_oidc_audience"></a> [oidc\_audience](#input\_oidc\_audience) | Expected OIDC audience for docker-compose-runner. | `string` | n/a | yes |
| <a name="input_oidc_expected_subs"></a> [oidc\_expected\_subs](#input\_oidc\_expected\_subs) | List of expected OIDC subjects for docker-compose-runner. | `list(string)` | n/a | yes |
| <a name="input_oidc_jwks_url"></a> [oidc\_jwks\_url](#input\_oidc\_jwks\_url) | JWKS URL for docker-compose-runner OIDC authentication. | `string` | n/a | yes |
| <a name="input_postgres_ingress_cidr_blocks"></a> [postgres\_ingress\_cidr\_blocks](#input\_postgres\_ingress\_cidr\_blocks) | CIDR blocks allowed to reach port 5432 (Traefik's TLS-routed Postgres entrypoint). [] = port closed. | `list(string)` | `[]` | no |
| <a name="input_project"></a> [project](#input\_project) | Used in resource names and labels. | `string` | n/a | yes |
| <a name="input_project_id"></a> [project\_id](#input\_project\_id) | GCP project the host's resources are created in. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | GCP region, e.g. europe-west1. | `string` | n/a | yes |
| <a name="input_registry_htpasswd"></a> [registry\_htpasswd](#input\_registry\_htpasswd) | htpasswd entries (bcrypt) for the built-in registry. Empty = derived from registry\_username/registry\_password. | `string` | `""` | no |
| <a name="input_registry_password"></a> [registry\_password](#input\_registry\_password) | Password of the built-in registry. Empty = generated. | `string` | `""` | no |
| <a name="input_registry_username"></a> [registry\_username](#input\_registry\_username) | User of the built-in registry. | `string` | `""` | no |
| <a name="input_root_volume_size"></a> [root\_volume\_size](#input\_root\_volume\_size) | Boot disk size in GB. | `number` | `30` | no |
| <a name="input_ssh_ip_range"></a> [ssh\_ip\_range](#input\_ssh\_ip\_range) | CIDR allowed SSH access. | `string` | n/a | yes |
| <a name="input_ssh_public_keys"></a> [ssh\_public\_keys](#input\_ssh\_public\_keys) | SSH public keys of the admin user (added through instance metadata; OS Login is turned off). | `list(string)` | n/a | yes |
| <a name="input_subnetwork"></a> [subnetwork](#input\_subnetwork) | Subnetwork (self link or name) the VM's network interface is placed in. | `string` | n/a | yes |
| <a name="input_swap_size_gb"></a> [swap\_size\_gb](#input\_swap\_size\_gb) | Swap file size on the boot disk. 0 = none. | `number` | `2` | no |
| <a name="input_swappiness"></a> [swappiness](#input\_swappiness) | vm.swappiness when a swap file is created. | `number` | `10` | no |
| <a name="input_walg_backup_retention_days"></a> [walg\_backup\_retention\_days](#input\_walg\_backup\_retention\_days) | Days to keep WAL-G backups in the bucket before automatic deletion. | `number` | `30` | no |
| <a name="input_walg_bucket_force_destroy"></a> [walg\_bucket\_force\_destroy](#input\_walg\_bucket\_force\_destroy) | Allow destroying the WAL-G bucket while it still contains backups. Leave false for anything you care about. | `bool` | `false` | no |
| <a name="input_zone"></a> [zone](#input\_zone) | Zone of the VM and the data disk (they must match), e.g. europe-west1-b. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_data_volume_id"></a> [data\_volume\_id](#output\_data\_volume\_id) | ID of the persistent data disk |
| <a name="output_domain"></a> [domain](#output\_domain) | Base domain |
| <a name="output_instance_id"></a> [instance\_id](#output\_instance\_id) | ID of the VM instance |
| <a name="output_instance_name"></a> [instance\_name](#output\_instance\_name) | Name of the VM instance |
| <a name="output_public_ip"></a> [public\_ip](#output\_public\_ip) | Static public IP of the VM; the A records for <domain> and *.<domain> point to it. |
| <a name="output_registry_password"></a> [registry\_password](#output\_registry\_password) | Password of the built-in registry (generated unless registry\_password was given) |
| <a name="output_registry_url"></a> [registry\_url](#output\_registry\_url) | Hostname of the built-in registry (empty when enable\_registry is false) |
| <a name="output_registry_username"></a> [registry\_username](#output\_registry\_username) | User of the built-in registry |
| <a name="output_service_account_email"></a> [service\_account\_email](#output\_service\_account\_email) | Service account of the VM (grant it further roles here) |
| <a name="output_snapshot_policy_id"></a> [snapshot\_policy\_id](#output\_snapshot\_policy\_id) | ID of the data disk snapshot schedule (null when enable\_disk\_snapshots is false) |
| <a name="output_walg_bucket"></a> [walg\_bucket](#output\_walg\_bucket) | Bucket holding the WAL-G backups |
<!-- END_TF_DOCS -->
