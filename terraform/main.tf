# 1. Solid Cloud Zone 조회
data "cloudstack_zone" "dku" {
  filter {
    name  = "name"
    value = "^DKU$"
  }
}


# 2. 실제 서비스 서버 4대 정의
locals {
  servers = {
    lb01 = {
      offering = "Small"
    }
    lb02 = {
      offering = "Small"
    }
    web01 = {
      offering = "Medium"
    }
    web02 = {
      offering = "Medium"
    }
  }
}

# 3. VM 3대 생성
resource "cloudstack_instance" "servers" {
  for_each = local.servers

  name             = "campusalert-${each.key}"
  service_offering = each.value.offering
  template         = "Ubuntu_24.04"
  zone             = data.cloudstack_zone.dku.name

  network_id = var.network_id

  user_data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    ssh_public_key = trimspace(file(pathexpand("~/.ssh/campusalert_ed25519.pub")))
  })

  start_vm = true
}

