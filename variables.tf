variable "vmm_provider_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent VMM Provider Profile this VMM domain is
    created under (class vmmProvP, DN format uni/vmmp-{vendor}, e.g.
    "uni/vmmp-VMware", "uni/vmmp-Kubernetes", "uni/vmmp-Microsoft"). Wired to the
    VMM domain's parent_dn.

    Unlike a tenant or application profile, the VMM Provider Profile is a fixed,
    vendor-scoped fabric object that ships with APIC — it is not created by this
    module suite. Required — a VMM domain cannot exist outside a VMM provider.
  EOT

  validation {
    condition     = can(regex("^uni/vmmp-[a-zA-Z0-9_.:-]+$", var.vmm_provider_dn))
    error_message = "vmm_provider_dn must be a VMM provider DN of the form uni/vmmp-{vendor} (e.g. uni/vmmp-VMware)."
  }
}

variable "vmm_domain" {
  description = <<-EOT
    The VMM domain to manage (resource aci_vmm_domain, class vmmDomP,
    DN uni/vmmp-{vendor}/dom-{name}).

    A VMM domain represents a virtualization manager (vCenter, Kubernetes,
    OpenStack, ...) integration point in the ACI policy model — the VLAN/VXLAN
    encapsulation pool, controllers, credentials, and vSwitch policy that bind
    APIC to that virtualization platform all compose under its Distinguished
    Name. The minimal call (only `name`) leaves every advanced knob at the
    provider's own computed default and only opts into the narrow, low-footprint
    feature toggles this suite treats as off-by-default (infra port groups, AVE
    mode, tag collection, VM-folder data retrieval, host-availability
    assurance) — nothing is enabled that the caller did not ask for.

    object({
      name = string # REQUIRED. VMM domain name; immutable — a change forces replacement. 1-64 chars.

      # Encapsulation / switch identity — left null (provider computed default) unless the caller has a specific requirement.
      default_encapsulation_mode = optional(string, null) # unspecified | vlan | vxlan.
      encapsulation_mode         = optional(string, null) # ivxlan | unknown | vlan | vxlan.
      switch_type                = optional(string, null) # cf | default | k8s | n1kv | nsx | nutanix_pc | nutanix_pe | openshift | ovs | rancher | rhev | unknown.
      custom_switch_name         = optional(string, null) # Custom vSwitch name; only meaningful for switch_type = "default" (VDS) deployments.
      switching_enforcement_preference = optional(string, null) # hw | sw | unknown.
      access_mode                = optional(string, null) # read-only | read-write.
      delimiter                  = optional(string, null) # AVE port-group naming delimiter.

      # AVE (Cisco ACI Virtual Edge) tuning — applicable only to AVE-mode domains.
      arp_learning = optional(string, null) # 0x0 | 0x1 | disabled | enabled.
      ave_time_out = optional(number, null) # Seconds AVE may remain non-working before vCenter acts.

      # Endpoint learning / inventory posture.
      endpoint_data_path_verification = optional(string, null) # epDpVerify | none.
      endpoint_inventory_type          = optional(string, null) # none | on-link.
      endpoint_retention_time          = optional(number, null) # Seconds an endpoint is retained after it ages out.
      multicast_address                = optional(string, null) # Domain-level multicast address (GIPo pool override).

      # Narrow, off-by-default feature toggles (secure by default — opt in explicitly).
      configure_infra_port_groups     = optional(bool, false) # Configure port groups for the virtual APIC.
      enable_ave_mode                 = optional(bool, false) # Enable Cisco ACI Virtual Edge mode.
      enable_tag_collection           = optional(bool, false) # Enable VM tag-data retrieval.
      enable_vm_folder_data_retrieval = optional(bool, false) # Enable VM-folder data retrieval.
      host_availability_assurance     = optional(bool, false) # Create a vSphere Proactive HA provider object.

      # Metadata tail (universal where supported — aci_vmm_domain has no
      # `description` attribute, unlike aci_tenant / aci_bridge_domain).
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      owner_key   = optional(string, null)                      # Client key for entity correlation.
      owner_tag   = optional(string, null)                      # Client tag (e.g. who/what created the object).
      annotations = optional(map(string), {})                   # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags        = optional(map(string), {})                   # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.

      # Typed relations (migrated resource shape) — bindings to fabric-scoped pools/policies by DN.
      relation_to_ip_address_pool = optional(object({          # fvnsRsVmmVswitchInstPToIpInstP — a static IP address pool, by DN.
        target_dn = string
      }), null)
      relation_to_lacp_enhanced_lag_policy = optional(object({ # An enhanced LACP lag policy, by DN.
        target_dn = string
      }), null)
      relation_to_multicast_pool = optional(object({           # fvnsRsVmmDomMcastAddrNs — the multicast address range pool, by DN.
        target_dn = string
      }), null)
      relation_to_vlan_pool = optional(object({                # infraRsVlanNs — the VLAN encapsulation ID-range pool, by DN.
        target_dn = string
      }), null)
    })
  EOT

  type = object({
    name = string

    default_encapsulation_mode       = optional(string, null)
    encapsulation_mode               = optional(string, null)
    switch_type                      = optional(string, null)
    custom_switch_name               = optional(string, null)
    switching_enforcement_preference = optional(string, null)
    access_mode                      = optional(string, null)
    delimiter                        = optional(string, null)

    arp_learning = optional(string, null)
    ave_time_out = optional(number, null)

    endpoint_data_path_verification = optional(string, null)
    endpoint_inventory_type         = optional(string, null)
    endpoint_retention_time         = optional(number, null)
    multicast_address               = optional(string, null)

    configure_infra_port_groups     = optional(bool, false)
    enable_ave_mode                 = optional(bool, false)
    enable_tag_collection           = optional(bool, false)
    enable_vm_folder_data_retrieval = optional(bool, false)
    host_availability_assurance     = optional(bool, false)

    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})

    relation_to_ip_address_pool          = optional(object({ target_dn = string }), null)
    relation_to_lacp_enhanced_lag_policy = optional(object({ target_dn = string }), null)
    relation_to_multicast_pool           = optional(object({ target_dn = string }), null)
    relation_to_vlan_pool                = optional(object({ target_dn = string }), null)
  })

  validation {
    condition     = length(var.vmm_domain.name) >= 1 && length(var.vmm_domain.name) <= 64
    error_message = "vmm_domain.name must be 1-64 characters (the ACI managed-object name limit)."
  }
  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.vmm_domain.name))
    error_message = "vmm_domain.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
  validation {
    condition     = var.vmm_domain.default_encapsulation_mode == null || contains(["unspecified", "vlan", "vxlan"], var.vmm_domain.default_encapsulation_mode)
    error_message = "vmm_domain.default_encapsulation_mode must be null or one of: unspecified, vlan, vxlan."
  }
  validation {
    condition     = var.vmm_domain.encapsulation_mode == null || contains(["ivxlan", "unknown", "vlan", "vxlan"], var.vmm_domain.encapsulation_mode)
    error_message = "vmm_domain.encapsulation_mode must be null or one of: ivxlan, unknown, vlan, vxlan."
  }
  validation {
    condition     = var.vmm_domain.switch_type == null || contains(["cf", "default", "k8s", "n1kv", "nsx", "nutanix_pc", "nutanix_pe", "openshift", "ovs", "rancher", "rhev", "unknown"], var.vmm_domain.switch_type)
    error_message = "vmm_domain.switch_type must be null or one of: cf, default, k8s, n1kv, nsx, nutanix_pc, nutanix_pe, openshift, ovs, rancher, rhev, unknown."
  }
  validation {
    condition     = var.vmm_domain.switching_enforcement_preference == null || contains(["hw", "sw", "unknown"], var.vmm_domain.switching_enforcement_preference)
    error_message = "vmm_domain.switching_enforcement_preference must be null or one of: hw, sw, unknown."
  }
  validation {
    condition     = var.vmm_domain.access_mode == null || contains(["read-only", "read-write"], var.vmm_domain.access_mode)
    error_message = "vmm_domain.access_mode must be null or one of: read-only, read-write."
  }
  validation {
    condition     = var.vmm_domain.arp_learning == null || contains(["0x0", "0x1", "disabled", "enabled"], var.vmm_domain.arp_learning)
    error_message = "vmm_domain.arp_learning must be null or one of: 0x0, 0x1, disabled, enabled."
  }
  validation {
    condition     = var.vmm_domain.endpoint_data_path_verification == null || contains(["epDpVerify", "none"], var.vmm_domain.endpoint_data_path_verification)
    error_message = "vmm_domain.endpoint_data_path_verification must be null or one of: epDpVerify, none."
  }
  validation {
    condition     = var.vmm_domain.endpoint_inventory_type == null || contains(["none", "on-link"], var.vmm_domain.endpoint_inventory_type)
    error_message = "vmm_domain.endpoint_inventory_type must be null or one of: none, on-link."
  }
}

variable "controllers" {
  description = <<-EOT
    Virtualization-manager controllers under this VMM domain (resource
    aci_vmm_controller, class vmmCtrlrP), as a map keyed by controller name.
    Empty (the default) creates no controllers.

    aci_vmm_controller is a classic (SDKv2) resource — relations are flat
    `relation_vmm_rs_*` DN-string attributes rather than typed `relation_to_*`
    objects. `relation_vmm_rs_acc` is the most common: bind a controller to a
    credential managed by this module's `credentials` map via
    `aci_vmm_credential.this["<key>"].id`.

    map(object({
      host_or_ip     = string           # REQUIRED. Hostname or IP of the vCenter/K8s/OpenStack controller. Create-only.
      root_cont_name = string           # REQUIRED. Top-level container name (e.g. the vCenter Datacenter name).
      mode                = optional(string, null) # cf | default | k8s | n1kv | nsx | openshift | ovs | rancher | rhev | unknown.
      stats_mode          = optional(string, null) # disabled | enabled | unknown.
      scope               = optional(string, null) # MicrosoftSCVMM | cloudfoundry | iaas | kubernetes | network | nsx | openshift | openstack | rhev | unmanaged | vm.
      vxlan_depl_pref     = optional(string, null) # nsx | vxlan.
      inventory_trig_st   = optional(string, null) # autoTriggered | triggered | untriggered.
      dvs_version         = optional(string, null)
      n1kv_stats_mode     = optional(string, null)
      port                = optional(number, null) # TCP port of the controller API, if non-default.
      annotation          = optional(string, "orchestrator:terraform")
      name_alias          = optional(string, null)
      relation_vmm_rs_acc             = optional(string, null)       # DN of an aci_vmm_credential (vmm:UsrAccP).
      relation_vmm_rs_ctrlr_p_mon_pol = optional(string, null)       # DN of a monitoring policy (mon:InfraPol).
      relation_vmm_rs_mcast_addr_ns   = optional(string, null)       # DN of a multicast address namespace (fvns:McastAddrInstP).
      relation_vmm_rs_mgmt_e_pg       = optional(string, null)       # DN of a management EPG (fv:EPg).
      relation_vmm_rs_vxlan_ns        = optional(string, null)       # DN of a VXLAN namespace (fvns:VxlanInstP).
      relation_vmm_rs_to_ext_dev_mgr  = optional(list(string), [])   # DNs of external device managers (extdev:MgrP).
    }))
  EOT

  type = map(object({
    host_or_ip                      = string
    root_cont_name                  = string
    mode                            = optional(string, null)
    stats_mode                      = optional(string, null)
    scope                           = optional(string, null)
    vxlan_depl_pref                 = optional(string, null)
    inventory_trig_st               = optional(string, null)
    dvs_version                     = optional(string, null)
    n1kv_stats_mode                 = optional(string, null)
    port                            = optional(number, null)
    annotation                      = optional(string, "orchestrator:terraform")
    name_alias                      = optional(string, null)
    relation_vmm_rs_acc             = optional(string, null)
    relation_vmm_rs_ctrlr_p_mon_pol = optional(string, null)
    relation_vmm_rs_mcast_addr_ns   = optional(string, null)
    relation_vmm_rs_mgmt_e_pg       = optional(string, null)
    relation_vmm_rs_vxlan_ns        = optional(string, null)
    relation_vmm_rs_to_ext_dev_mgr  = optional(list(string), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, c in var.controllers : length(k) >= 1 && length(k) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", k))
    ])
    error_message = "Every controllers map key must be 1-64 characters, matching ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)."
  }
  validation {
    condition = alltrue([
      for k, c in var.controllers : c.mode == null || contains(["cf", "default", "k8s", "n1kv", "nsx", "openshift", "ovs", "rancher", "rhev", "unknown"], c.mode)
    ])
    error_message = "Every controllers[*].mode must be null or one of: cf, default, k8s, n1kv, nsx, openshift, ovs, rancher, rhev, unknown."
  }
  validation {
    condition = alltrue([
      for k, c in var.controllers : c.stats_mode == null || contains(["disabled", "enabled", "unknown"], c.stats_mode)
    ])
    error_message = "Every controllers[*].stats_mode must be null or one of: disabled, enabled, unknown."
  }
  validation {
    condition = alltrue([
      for k, c in var.controllers : c.scope == null || contains(["MicrosoftSCVMM", "cloudfoundry", "iaas", "kubernetes", "network", "nsx", "openshift", "openstack", "rhev", "unmanaged", "vm"], c.scope)
    ])
    error_message = "Every controllers[*].scope must be null or one of: MicrosoftSCVMM, cloudfoundry, iaas, kubernetes, network, nsx, openshift, openstack, rhev, unmanaged, vm."
  }
  validation {
    condition = alltrue([
      for k, c in var.controllers : c.vxlan_depl_pref == null || contains(["nsx", "vxlan"], c.vxlan_depl_pref)
    ])
    error_message = "Every controllers[*].vxlan_depl_pref must be null or one of: nsx, vxlan."
  }
  validation {
    condition = alltrue([
      for k, c in var.controllers : c.inventory_trig_st == null || contains(["autoTriggered", "triggered", "untriggered"], c.inventory_trig_st)
    ])
    error_message = "Every controllers[*].inventory_trig_st must be null or one of: autoTriggered, triggered, untriggered."
  }
}

variable "credentials" {
  description = <<-EOT
    Virtualization-manager credentials under this VMM domain (resource
    aci_vmm_credential, class vmmUsrAccP), as a map keyed by credential name.
    Empty (the default) creates no credentials. Bind a controller to a
    credential via `controllers[*].relation_vmm_rs_acc` pointing at
    `aci_vmm_credential.this["<key>"].id`.

    This variable itself is NOT marked sensitive at the top level — doing so
    would make the map keys sensitive too and Terraform forbids a sensitive
    value as a `for_each` key. Instead, `password` is individually wrapped with
    `sensitive()` in main.tf before being passed to the resource, so its value
    is redacted from plan/apply output without blocking `for_each` addressing
    by credential name. Prefer provisioning the password out of band (e.g. a
    secrets-manager data source in the caller) over a plaintext literal in
    configuration.

    map(object({
      username    = optional(string, null)                    # Username for the virtualization manager.
      password    = optional(string, null)                     # Password. Excluded from the resource's own lifecycle diffing by the provider.
      description = optional(string, null)
      name_alias  = optional(string, null)
      annotation  = optional(string, "orchestrator:terraform")
      owner_key   = optional(string, null)
      owner_tag   = optional(string, null)
      annotations = optional(map(string), {})
      tags        = optional(map(string), {})
    }))
  EOT

  type = map(object({
    username    = optional(string, null)
    password    = optional(string, null)
    description = optional(string, null)
    name_alias  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, c in var.credentials : length(k) >= 1 && length(k) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", k))
    ])
    error_message = "Every credentials map key must be 1-64 characters, matching ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)."
  }
}

variable "vswitch_policy" {
  description = <<-EOT
    The vSwitch policy override for this VMM domain (resource
    aci_vswitch_policy, class vmmVSwitchPolicyCont, DN
    uni/vmmp-{vendor}/dom-{name}/vswitchpolcont) — a singleton object per VMM
    domain. `null` (the default) manages no vSwitch policy override at all.

    object({
      relation_vmm_rs_vswitch_override_cdp_if_pol   = optional(string, null) # DN of a CDP interface policy (cdp:IfPol).
      relation_vmm_rs_vswitch_override_fw_pol       = optional(string, null) # DN of a firewall policy (nws:FwPol).
      relation_vmm_rs_vswitch_override_lacp_pol     = optional(string, null) # DN of a LACP lag policy (lacp:LagPol).
      relation_vmm_rs_vswitch_override_lldp_if_pol  = optional(string, null) # DN of an LLDP interface policy (lldp:IfPol).
      relation_vmm_rs_vswitch_override_mcp_if_pol   = optional(string, null) # DN of a Miscabling Protocol policy (mcp:IfPol).
      relation_vmm_rs_vswitch_override_mtu_pol      = optional(string, null) # DN of an MTU/L2 instance policy (l2:InstPol).
      relation_vmm_rs_vswitch_override_stp_pol      = optional(string, null) # DN of a spanning-tree interface policy (stp:IfPol).
      annotation  = optional(string, "orchestrator:terraform")
      description = optional(string, null)
      name_alias  = optional(string, null)
      exporter_policies = optional(map(object({          # NetFlow exporter policies, keyed by a stable natural key.
        target_dn             = string                   # REQUIRED. DN of the NetFlow exporter policy target.
        active_flow_time_out   = optional(number, null)   # Seconds before an active flow is force-exported.
        idle_flow_time_out     = optional(number, null)   # Seconds of inactivity before a flow is exported.
        sampling_rate          = optional(number, null)   # 1-in-N packet sampling rate.
      })), {})
    })
  EOT

  type = object({
    relation_vmm_rs_vswitch_override_cdp_if_pol  = optional(string, null)
    relation_vmm_rs_vswitch_override_fw_pol      = optional(string, null)
    relation_vmm_rs_vswitch_override_lacp_pol    = optional(string, null)
    relation_vmm_rs_vswitch_override_lldp_if_pol = optional(string, null)
    relation_vmm_rs_vswitch_override_mcp_if_pol  = optional(string, null)
    relation_vmm_rs_vswitch_override_mtu_pol     = optional(string, null)
    relation_vmm_rs_vswitch_override_stp_pol     = optional(string, null)
    annotation                                   = optional(string, "orchestrator:terraform")
    description                                  = optional(string, null)
    name_alias                                   = optional(string, null)
    exporter_policies = optional(map(object({
      target_dn            = string
      active_flow_time_out = optional(number, null)
      idle_flow_time_out   = optional(number, null)
      sampling_rate        = optional(number, null)
    })), {})
  })
  default = null
}

variable "vmm_uplink_container" {
  description = <<-EOT
    The uplink container for this VMM domain (resource aci_vmm_uplink_container,
    class vmmUplinkPCont, DN uni/vmmp-{vendor}/dom-{name}/uplinkpcont) — a
    singleton object per VMM domain that declares how many physical uplinks the
    virtual switch has. `null` (the default) manages no uplink container, and
    `uplink_policies` must then be empty (an uplink policy cannot exist without
    its container).

    object({
      number_of_uplinks = number                                # REQUIRED. Count of physical uplinks on the virtual switch.
      annotation        = optional(string, "orchestrator:terraform")
      name_alias        = optional(string, null)
      annotations       = optional(map(string), {})             # ACI tagAnnotation {key,value} pairs, given as a {key = value} map.
      tags              = optional(map(string), {})             # ACI tagTag {key,value} pairs, given as a {key = value} map.
    })
  EOT

  type = object({
    number_of_uplinks = number
    annotation        = optional(string, "orchestrator:terraform")
    name_alias        = optional(string, null)
    annotations       = optional(map(string), {})
    tags              = optional(map(string), {})
  })
  default = null

  validation {
    condition     = var.vmm_uplink_container == null || var.vmm_uplink_container.number_of_uplinks >= 1
    error_message = "vmm_uplink_container.number_of_uplinks must be a positive integer (at least 1 uplink)."
  }
}

variable "uplink_policies" {
  description = <<-EOT
    Named uplinks under this VMM domain's uplink container (resource
    aci_vmm_uplink_policy, class vmmUplinkP, DN
    uni/vmmp-{vendor}/dom-{name}/uplinkpcont/uplinkp-{uplink_id}), as a map
    keyed by the uplink identifier (`uplink_id`). Empty (the default) creates no
    uplink policies. Requires `vmm_uplink_container` to be set — an uplink
    policy cannot exist without its parent container.

    map(object({
      uplink_name = string                                     # REQUIRED. Display name for this uplink (e.g. "uplink-1").
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      annotations = optional(map(string), {})                  # ACI tagAnnotation {key,value} pairs, given as a {key = value} map.
      tags        = optional(map(string), {})                  # ACI tagTag {key,value} pairs, given as a {key = value} map.
    }))
  EOT

  type = map(object({
    uplink_name = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = length(var.uplink_policies) == 0 || var.vmm_uplink_container != null
    error_message = "uplink_policies requires vmm_uplink_container to be set (an uplink policy cannot exist without its uplink container)."
  }
}
