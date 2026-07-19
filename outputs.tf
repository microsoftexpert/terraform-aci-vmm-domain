output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the VMM domain — uni/vmmp-{vendor}/dom-{name}.
    This is the primary cross-module reference: pass it as the VMM-domain
    binding input to application-EPG / physical-domain-style association
    modules, or reference it directly as `vmm_domain_dn`.
  EOT
  value       = aci_vmm_domain.this.id
}

output "name" {
  description = "The VMM domain name (vmmDomP.name)."
  value       = aci_vmm_domain.this.name
}

output "controller_dns" {
  description = "Map of controller key => controller DN (vmmCtrlrP) for every managed controller."
  value       = { for k, c in aci_vmm_controller.this : k => c.id }
}

output "credential_dns" {
  description = "Map of credential key => credential DN (vmmUsrAccP) for every managed credential. Contains no secret material — only DNs."
  value       = { for k, c in aci_vmm_credential.this : k => c.id }
}

output "vswitch_policy_dn" {
  description = "DN of the vSwitch policy (vmmVSwitchPolicyCont), if `vswitch_policy` was set; null otherwise."
  value       = try(aci_vswitch_policy.this["this"].id, null)
}

output "vmm_uplink_container_dn" {
  description = "DN of the uplink container (vmmUplinkPCont), if `vmm_uplink_container` was set; null otherwise."
  value       = try(aci_vmm_uplink_container.this["this"].id, null)
}

output "uplink_policy_dns" {
  description = "Map of uplink_id => uplink policy DN (vmmUplinkP) for every managed uplink policy."
  value       = { for k, u in aci_vmm_uplink_policy.this : k => u.id }
}
