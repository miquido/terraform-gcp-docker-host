## [1.1.1](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/compare/v1.1.0...v1.1.1) (2026-12-01)


### Bug Fixes

* **deps:** update terraform github.com/miquido/terraform-docker-host to v2.5.0 ([7d8efd1](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/commit/7d8efd11404b9a5d8a596a94b866956ee8884b4b))

# [1.1.0](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/compare/v1.0.1...v1.1.0) (2026-11-26)


### Features

* autoheal service on by default (still opt-in per container) ([fef8860](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/commit/fef88608c8366bda75f2edd0bc3fbaff094dca0e))

## [1.0.1](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/compare/v1.0.0...v1.0.1) (2026-11-26)


### Bug Fixes

* docker-compose-runner v1.5.0 by default (rolls a failed deploy back to the last good one) ([26ac2cf](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/commit/26ac2cf2db03d89dd3dee9ed99d91f95d729916c))

# 1.0.0 (2026-11-18)


### Features

* gcp-docker-host module and complete example ([1fd75ee](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/commit/1fd75eea0c38cb8e93af7b5c15bafd5932ce6acb))
* ship container logs to Cloud Logging (gcplogs driver, enable_cloud_logging) ([8355b64](https://gitlab.miquido.com/miquido/terraform/gcp-docker-host/commit/8355b647e6cc2c5ba56f8b9751b0df135ca6105d))
