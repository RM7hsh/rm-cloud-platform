output "core_vms" {
  value = merge(
    { for k, m in module.pve5_core : k => { ip = m.ip_address, vm_id = m.vm_id, node = m.node_name } },
    { for k, m in module.pve6_core : k => { ip = m.ip_address, vm_id = m.vm_id, node = m.node_name } }
  )
}
