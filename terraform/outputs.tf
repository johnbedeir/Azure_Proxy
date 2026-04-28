output "proxy_public_ip" {
  description = "Open this in a browser (HTTP) — traffic is proxied to the private backend."
  value       = azurerm_public_ip.proxy.ip_address
}

output "backend_private_ip" {
  description = "Private IP of the backend (no direct public access)."
  value       = azurerm_network_interface.backend.private_ip_address
}

output "proxy_public_ip_resource_id" {
  description = "Public IP resource ID for the proxy (Azure naming)."
  value       = azurerm_public_ip.proxy.id
}

output "proxy_admin_password" {
  description = "Random admin password for both VMs when ssh_public_key is unset (sensitive; lab only)."
  value       = length(random_password.vm) > 0 ? random_password.vm[0].result : null
  sensitive   = true
}

output "validation_hint" {
  description = "Quick checks that match the tutorial."
  value       = <<-EOT
    Success: curl http://${azurerm_public_ip.proxy.ip_address} returns "Hello from private backend".
    Backend should NOT answer on port 3000 from the internet — only the proxy (via ASG) may reach port 3000.
  EOT
}
