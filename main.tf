# ── Keystone: the VMM domain ─────────────────────────────────────────────────────
# The VMM domain (vmmDomP) is the APIC-side integration point for a
# virtualization manager; its id is the Distinguished Name
# uni/vmmp-{vendor}/dom-{name}. `name` is immutable — a change forces a new
# domain. The parent VMM Provider Profile (vmmProvP, a fixed vendor-scoped
# fabric object) is referenced through parent_dn.
resource "aci_vmm_domain" "this" {
  parent_dn = var.vmm_provider_dn
  name      = var.vmm_domain.name

  default_encapsulation_mode       = var.vmm_domain.default_encapsulation_mode
  encapsulation_mode               = var.vmm_domain.encapsulation_mode
  switch_type                      = var.vmm_domain.switch_type
  custom_switch_name               = var.vmm_domain.custom_switch_name
  switching_enforcement_preference = var.vmm_domain.switching_enforcement_preference
  access_mode                      = var.vmm_domain.access_mode
  delimiter                        = var.vmm_domain.delimiter

  arp_learning = var.vmm_domain.arp_learning
  ave_time_out = var.vmm_domain.ave_time_out == null ? null : tostring(var.vmm_domain.ave_time_out)

  endpoint_data_path_verification = var.vmm_domain.endpoint_data_path_verification
  endpoint_inventory_type         = var.vmm_domain.endpoint_inventory_type
  endpoint_retention_time         = var.vmm_domain.endpoint_retention_time == null ? null : tostring(var.vmm_domain.endpoint_retention_time)
  multicast_address               = var.vmm_domain.multicast_address

  # Narrow, off-by-default feature toggles. Booleans surfaced as bool for
  # ergonomics and rendered to the provider's "yes"/"no" strings.
  configure_infra_port_groups     = var.vmm_domain.configure_infra_port_groups ? "yes" : "no"
  enable_ave_mode                 = var.vmm_domain.enable_ave_mode ? "yes" : "no"
  enable_tag_collection           = var.vmm_domain.enable_tag_collection ? "yes" : "no"
  enable_vm_folder_data_retrieval = var.vmm_domain.enable_vm_folder_data_retrieval ? "yes" : "no"
  host_availability_assurance     = var.vmm_domain.host_availability_assurance ? "yes" : "no"

  # Metadata tail.
  annotation = var.vmm_domain.annotation
  name_alias = var.vmm_domain.name_alias
  owner_key  = var.vmm_domain.owner_key
  owner_tag  = var.vmm_domain.owner_tag

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps
  # for ergonomics and converted to the provider's {key, value} object shape.
  # Left unmanaged (null) when empty so the module never fights
  # provider-computed state.
  annotations = length(var.vmm_domain.annotations) > 0 ? [
    for k, v in var.vmm_domain.annotations : { key = k, value = v }
  ] : null
  tags = length(var.vmm_domain.tags) > 0 ? [
    for k, v in var.vmm_domain.tags : { key = k, value = v }
  ] : null

  # Typed relations (migrated resource shape) to fabric-scoped pools/policies,
  # referenced by DN (these objects live outside the tenant/VMM-domain
  # hierarchy, so — unlike tenant-scoped relations — there is no "by name"
  # shorthand). Null leaves each relation unmanaged.
  relation_to_ip_address_pool = var.vmm_domain.relation_to_ip_address_pool == null ? null : {
    target_dn = var.vmm_domain.relation_to_ip_address_pool.target_dn
  }
  relation_to_lacp_enhanced_lag_policy = var.vmm_domain.relation_to_lacp_enhanced_lag_policy == null ? null : {
    target_dn = var.vmm_domain.relation_to_lacp_enhanced_lag_policy.target_dn
  }
  relation_to_multicast_pool = var.vmm_domain.relation_to_multicast_pool == null ? null : {
    target_dn = var.vmm_domain.relation_to_multicast_pool.target_dn
  }
  relation_to_vlan_pool = var.vmm_domain.relation_to_vlan_pool == null ? null : {
    target_dn = var.vmm_domain.relation_to_vlan_pool.target_dn
  }

  # The keystone also exposes an inline `vmm_uplink_container` nested attribute
  # (with its own nested uplink_policies). This module manages the uplink
  # container and its uplink policies through the dedicated child resources
  # below instead, so that attribute is deliberately left unset here to avoid
  # two code paths fighting over the same child objects.
}

# ── Children: controllers ────────────────────────────────────────────────────────
# One aci_vmm_controller (vmmCtrlrP) per entry, iterated with for_each over a
# keyed map so inserts/removals never churn the whole set. aci_vmm_controller is
# a classic (SDKv2) resource: relations are flat relation_vmm_rs_* DN strings,
# not typed relation_to_* objects.
resource "aci_vmm_controller" "this" {
  for_each = var.controllers

  vmm_domain_dn  = aci_vmm_domain.this.id
  name           = each.key
  host_or_ip     = each.value.host_or_ip
  root_cont_name = each.value.root_cont_name

  mode              = each.value.mode
  stats_mode        = each.value.stats_mode
  scope             = each.value.scope
  vxlan_depl_pref   = each.value.vxlan_depl_pref
  inventory_trig_st = each.value.inventory_trig_st
  dvs_version       = each.value.dvs_version
  n1kv_stats_mode   = each.value.n1kv_stats_mode
  port              = each.value.port == null ? null : tostring(each.value.port)

  annotation = each.value.annotation
  name_alias = each.value.name_alias

  relation_vmm_rs_acc             = each.value.relation_vmm_rs_acc
  relation_vmm_rs_ctrlr_p_mon_pol = each.value.relation_vmm_rs_ctrlr_p_mon_pol
  relation_vmm_rs_mcast_addr_ns   = each.value.relation_vmm_rs_mcast_addr_ns
  relation_vmm_rs_mgmt_e_pg       = each.value.relation_vmm_rs_mgmt_e_pg
  relation_vmm_rs_vxlan_ns        = each.value.relation_vmm_rs_vxlan_ns
  relation_vmm_rs_to_ext_dev_mgr  = each.value.relation_vmm_rs_to_ext_dev_mgr
}

# ── Children: credentials ────────────────────────────────────────────────────────
# One aci_vmm_credential (vmmUsrAccP) per entry. `password` is a sensitive
# provider attribute excluded from lifecycle diffing; this module wraps it in
# sensitive() at the point of use (see below) rather than marking the whole
# `credentials` variable sensitive, since a sensitive value cannot be used as a
# for_each key.
resource "aci_vmm_credential" "this" {
  for_each = var.credentials

  parent_dn = aci_vmm_domain.this.id
  name      = each.key

  username = each.value.username
  # Wrapped with sensitive() (not a top-level `sensitive = true` on the
  # variable) so the value is redacted from plan/apply output while the
  # credentials map itself can still be used as a for_each key.
  password    = sensitive(each.value.password)
  description = each.value.description
  name_alias  = each.value.name_alias
  annotation  = each.value.annotation
  owner_key   = each.value.owner_key
  owner_tag   = each.value.owner_tag

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Child: vSwitch policy (singleton) ────────────────────────────────────────────
# aci_vswitch_policy (vmmVSwitchPolicyCont) has a fixed RN (vswitchpolcont) — at
# most one exists per VMM domain. Modeled as for_each over a 0-or-1-entry map
# (never count) so it composes the same way as every other child while staying
# genuinely optional.
resource "aci_vswitch_policy" "this" {
  for_each = var.vswitch_policy == null ? {} : { "this" = var.vswitch_policy }

  vmm_domain_dn = aci_vmm_domain.this.id

  relation_vmm_rs_vswitch_override_cdp_if_pol  = each.value.relation_vmm_rs_vswitch_override_cdp_if_pol
  relation_vmm_rs_vswitch_override_fw_pol      = each.value.relation_vmm_rs_vswitch_override_fw_pol
  relation_vmm_rs_vswitch_override_lacp_pol    = each.value.relation_vmm_rs_vswitch_override_lacp_pol
  relation_vmm_rs_vswitch_override_lldp_if_pol = each.value.relation_vmm_rs_vswitch_override_lldp_if_pol
  relation_vmm_rs_vswitch_override_mcp_if_pol  = each.value.relation_vmm_rs_vswitch_override_mcp_if_pol
  relation_vmm_rs_vswitch_override_mtu_pol     = each.value.relation_vmm_rs_vswitch_override_mtu_pol
  relation_vmm_rs_vswitch_override_stp_pol     = each.value.relation_vmm_rs_vswitch_override_stp_pol

  annotation  = each.value.annotation
  description = each.value.description
  name_alias  = each.value.name_alias

  dynamic "relation_vmm_rs_vswitch_exporter_pol" {
    for_each = each.value.exporter_policies
    content {
      target_dn            = relation_vmm_rs_vswitch_exporter_pol.value.target_dn
      active_flow_time_out = relation_vmm_rs_vswitch_exporter_pol.value.active_flow_time_out == null ? null : tostring(relation_vmm_rs_vswitch_exporter_pol.value.active_flow_time_out)
      idle_flow_time_out   = relation_vmm_rs_vswitch_exporter_pol.value.idle_flow_time_out == null ? null : tostring(relation_vmm_rs_vswitch_exporter_pol.value.idle_flow_time_out)
      sampling_rate        = relation_vmm_rs_vswitch_exporter_pol.value.sampling_rate == null ? null : tostring(relation_vmm_rs_vswitch_exporter_pol.value.sampling_rate)
    }
  }
}

# ── Child: uplink container (singleton) ──────────────────────────────────────────
# aci_vmm_uplink_container (vmmUplinkPCont) also has a fixed RN
# (uplinkpcont) — at most one per VMM domain. Same 0-or-1 for_each pattern.
resource "aci_vmm_uplink_container" "this" {
  for_each = var.vmm_uplink_container == null ? {} : { "this" = var.vmm_uplink_container }

  parent_dn         = aci_vmm_domain.this.id
  number_of_uplinks = tostring(each.value.number_of_uplinks)

  annotation = each.value.annotation
  name_alias = each.value.name_alias

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: uplink policies ────────────────────────────────────────────────────
# One aci_vmm_uplink_policy (vmmUplinkP) per entry, keyed by uplink_id, created
# under the single uplink container above. Gated by the uplink_policies
# validation (requires vmm_uplink_container to be set), so this reference is
# always resolvable when for_each is non-empty.
resource "aci_vmm_uplink_policy" "this" {
  for_each = var.uplink_policies

  parent_dn   = aci_vmm_uplink_container.this["this"].id
  uplink_id   = each.key
  uplink_name = each.value.uplink_name

  annotation = each.value.annotation
  name_alias = each.value.name_alias

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}
