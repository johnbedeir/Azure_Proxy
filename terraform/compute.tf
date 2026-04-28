resource "azurerm_public_ip" "proxy" {
  name                = "${var.project_name}-proxy-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = {
    Name = "${var.project_name}-proxy-pip"
  }
}

resource "azurerm_network_interface" "backend" {
  name                = "${var.project_name}-backend-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.private.id
    private_ip_address_allocation = "Dynamic"
  }

  tags = {
    Name = "${var.project_name}-backend-nic"
  }
}

resource "azurerm_linux_virtual_machine" "backend" {
  name                = "${var.project_name}-backend"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.vm_size
  admin_username      = var.admin_username

  network_interface_ids = [
    azurerm_network_interface.backend.id,
  ]

  os_disk {
    name                 = "${var.project_name}-backend-os"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  disable_password_authentication = var.ssh_public_key != null
  admin_password                  = var.ssh_public_key == null ? random_password.vm[0].result : null

  dynamic "admin_ssh_key" {
    for_each = var.ssh_public_key != null ? [1] : []
    content {
      username   = var.admin_username
      public_key = var.ssh_public_key
    }
  }

  custom_data = base64encode(file("${path.module}/templates/backend_user_data.sh"))

  tags = {
    Name = "${var.project_name}-backend"
  }
}

resource "azurerm_network_interface" "proxy" {
  name                = "${var.project_name}-proxy-nic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "external"
    subnet_id                     = azurerm_subnet.public.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.proxy.id
  }

  tags = {
    Name = "${var.project_name}-proxy-nic"
  }
}

resource "azurerm_network_interface_application_security_group_association" "proxy" {
  network_interface_id          = azurerm_network_interface.proxy.id
  application_security_group_id = azurerm_application_security_group.proxy.id
}

resource "azurerm_linux_virtual_machine" "proxy" {
  name                = "${var.project_name}-proxy"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  size                = var.vm_size
  admin_username      = var.admin_username

  network_interface_ids = [
    azurerm_network_interface.proxy.id,
  ]

  os_disk {
    name                 = "${var.project_name}-proxy-os"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  disable_password_authentication = var.ssh_public_key != null
  admin_password                  = var.ssh_public_key == null ? random_password.vm[0].result : null

  dynamic "admin_ssh_key" {
    for_each = var.ssh_public_key != null ? [1] : []
    content {
      username   = var.admin_username
      public_key = var.ssh_public_key
    }
  }

  custom_data = base64encode(templatefile("${path.module}/templates/proxy_user_data.sh.tftpl", {
    backend_private_ip = azurerm_network_interface.backend.private_ip_address
  }))

  tags = {
    Name = "${var.project_name}-proxy"
  }

  depends_on = [
    azurerm_linux_virtual_machine.backend,
    azurerm_network_interface_application_security_group_association.proxy,
  ]
}
