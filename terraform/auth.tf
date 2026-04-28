resource "random_password" "vm" {
  count = var.ssh_public_key == null ? 1 : 0

  length  = 20
  special = true
}
