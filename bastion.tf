resource "azurerm_subnet" "bastion" {
  name = "admin"
  resource_group_name = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes = ["10.0.48.0/24"]
}
resource "azurerm_public_ip" "bastion" {
  name = "${var.aks_cluster_name}-admin-ip"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method = "Static"
  sku = "Standard"
}
resource "azurerm_network_security_group" "bastion" {
  name = "${var.aks_cluster_name}-admin-nsg"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  security_rule {
    name = "SSH-trusted"
    priority = 100
    direction = "Inbound"
    access = "Allow"
    protocol = "Tcp"
    source_port_range = "*"
    destination_port_range = "22"
    source_address_prefixes = var.api_allowed_cidrs
    destination_address_prefix = "*"
  }
  security_rule {
    name = "Deny-other-inbound"
    priority = 200
    direction = "Inbound"
    access = "Deny"
    protocol = "*"
    source_port_range = "*"
    destination_port_range = "*"
    source_address_prefix = "*"
    destination_address_prefix = "*"
  }
}
resource "azurerm_network_interface" "bastion" {
  name = "${var.aks_cluster_name}-admin-nic"
  location = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  ip_configuration {
    name = "primary"
    subnet_id = azurerm_subnet.bastion.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id = azurerm_public_ip.bastion.id
  }
}
resource "azurerm_network_interface_security_group_association" "bastion" {
  network_interface_id = azurerm_network_interface.bastion.id
  network_security_group_id = azurerm_network_security_group.bastion.id
}
resource "azurerm_linux_virtual_machine" "bastion" {
  name = "${var.aks_cluster_name}-admin"
  resource_group_name = azurerm_resource_group.main.name
  location = azurerm_resource_group.main.location
  size = var.bastion_vm_size
  admin_username = "boomiadmin"
  disable_password_authentication = true
  network_interface_ids = [azurerm_network_interface.bastion.id]
  admin_ssh_key {
    username = "boomiadmin"
    public_key = var.bastion_ssh_public_key
  }
  os_disk {
    caching = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }
  source_image_reference {
    publisher = "Canonical"
    offer = "0001-com-ubuntu-server-jammy"
    sku = "22_04-lts-gen2"
    version = "latest"
  }
  custom_data = base64encode(<<-CLOUD
#cloud-config
package_update: true
packages:
  - nfs-common
runcmd:
  - [mkdir, -p, /mnt/boomi]
  - [sh, -c, 'echo "${azurerm_netapp_volume.runtime.mount_ip_addresses[0]}:/${azurerm_netapp_volume.runtime.volume_path} /mnt/boomi nfs4 rw,hard,_netdev,nofail,x-systemd.automount,vers=4.1 0 0" >> /etc/fstab']
  - [systemctl, daemon-reload]
  - [systemctl, start, mnt-boomi.automount]
CLOUD
  )
  depends_on = [azurerm_network_interface_security_group_association.bastion]
}
output "bastion_ssh_command" {
  value = "ssh boomiadmin@${azurerm_public_ip.bastion.ip_address}"
}
output "bastion_mount_path" {
  value = "/mnt/boomi"
}
