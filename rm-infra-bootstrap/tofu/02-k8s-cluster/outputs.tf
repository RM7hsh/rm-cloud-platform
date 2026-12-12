output "k8s_vms" {
  value = merge(
    { for k, m in module.pve5_k8s : k => { ip = m.ip_address, vm_id = m.vm_id, node = m.node_name } },
    { for k, m in module.pve6_k8s : k => { ip = m.ip_address, vm_id = m.vm_id, node = m.node_name } }
  )
}
