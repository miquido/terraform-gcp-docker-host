output "public_ip" {
  value = module.docker_host.public_ip
}

output "domain" {
  value = module.docker_host.domain
}

output "registry_url" {
  value = module.docker_host.registry_url
}

output "registry_username" {
  value = module.docker_host.registry_username
}

output "registry_password" {
  value     = module.docker_host.registry_password
  sensitive = true
}
