output "zone_name" {
  value = data.cloudstack_zone.dku.name
}

output "server_ips" {
  description = "Private IP addresses of CampusAlert servers"

  value = {
    for name, vm in cloudstack_instance.servers :
    name => vm.ip_address
  }
}