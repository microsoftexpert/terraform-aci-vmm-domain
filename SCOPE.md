# SCOPE.md — terraform-aci-vmm-domain

## Design intent

Manage a Cisco ACI **VMM domain** together with the objects that only make sense inside it — its
**controllers**, **credentials**, **vSwitch policy**, and **uplink topology** — as one coherent unit, so a
virtualization-manager integration (vCenter, Kubernetes, OpenStack, ...) is authored, versioned, and
reviewed atomically. The VMM domain (`aci_vmm_domain`, class `vmmDomP`, DN `uni/vmmp-{vendor}/dom-{name}`)
is the keystone; its controllers (`aci_vmm_controller`), credentials (`aci_vmm_credential`), vSwitch policy
(`aci_vswitch_policy`), uplink container (`aci_vmm_uplink_container`), and uplink policies
(`aci_vmm_uplink_policy`) are all meaningless without the domain, so they live here. The parent VMM Provider
Profile is a fixed, vendor-scoped fabric object that ships with APIC — it is not owned by any module in this
suite — and any fabric-scoped pools/policies referenced by DN (VLAN pool, multicast pool, IP address pool,
LACP/CDP/LLDP/MCP/MTU/STP policies) are owned by their own modules and consumed by reference.

## In scope

- `aci_vmm_domain.this` — the VMM domain (single keystone), including its encapsulation/switch identity,
  endpoint-learning posture, the off-by-default feature toggles, the metadata tail, the `annotations` /
  `tags` key-value lists, and the typed relations `relation_to_ip_address_pool`,
  `relation_to_lacp_enhanced_lag_policy`, `relation_to_multicast_pool`, and `relation_to_vlan_pool`.
- `aci_vmm_controller.this` — controllers under the domain, `for_each` over a typed `controllers` map keyed
  by controller name.
- `aci_vmm_credential.this` — credentials under the domain, `for_each` over a typed `credentials` map keyed
  by credential name; bound to a controller via `controllers[*].relation_vmm_rs_acc`.
- `aci_vswitch_policy.this` — the domain's vSwitch policy override, a singleton modeled as `for_each` over a
  0-or-1-entry map derived from the nullable `vswitch_policy` object.
- `aci_vmm_uplink_container.this` — the domain's uplink container, a singleton modeled the same way from the
  nullable `vmm_uplink_container` object.
- `aci_vmm_uplink_policy.this` — named uplinks under the uplink container, `for_each` over a typed
  `uplink_policies` map keyed by `uplink_id`.

## Out of scope / consumed by DN

- The parent VMM Provider Profile (`vmm_provider_dn`) — a fixed, vendor-scoped object built into APIC
  (`uni/vmmp-{vendor}`); no module in this suite creates it.
- The VLAN pool, multicast pool, IP address pool, and LACP enhanced lag policy referenced by the domain's
  typed relations — owned by their own modules and consumed by DN.
- The CDP/firewall/LACP/LLDP/MCP/MTU/STP interface policies and NetFlow exporter targets referenced by
  `vswitch_policy`'s flat relations — owned by their own modules and consumed by DN.
- Any monitoring policy, management EPG, multicast address namespace, VXLAN namespace, or external device
  manager referenced by `controllers[*].relation_vmm_rs_*` — owned by their own modules and consumed by DN.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `vmm_provider_dn` | string (DN) | fixed APIC system object (`uni/vmmp-{vendor}`) — not created by this suite |
| `vmm_domain` | object({...}) | caller (name + encapsulation/switch posture + metadata + typed relations) |
| `controllers` | map(object({...})) | caller |
| `credentials` | map(object({...})) | caller |
| `vswitch_policy` | object({...}) | caller |
| `vmm_uplink_container` | object({...}) | caller |
| `uplink_policies` | map(object({...})) | caller |

## 🔑 Required APIC Roles & Privileges

- **Create / modify the VMM domain, controllers, credentials, vSwitch policy, and uplinks:** the `admin`
  role (or a custom role with write privilege over VMM domain profiles / access policies) scoped to the
  `all` security domain — VMM domain administration is a fabric-infrastructure action, not tenant-scoped.
- **Referenced VLAN pool, multicast pool, IP address pool, LACP enhanced lag policy, and interface
  policies:** **read** privilege on each object named by DN in the typed and flat relations.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and
  authenticated by the caller (never in this module); in production, `insecure = false` with proper CA
  trust.
- The parent VMM Provider Profile for the chosen vendor exists (fixed, ships with APIC).
- APIC's Global AES passphrase encryption is enabled — controller credentials cannot be stored until it is
  configured.
- Any VLAN pool, multicast pool, IP address pool, or LACP enhanced lag policy referenced by the domain's
  typed relations already exists, so the provider's DN validation passes.
- Any interface policies referenced by `vswitch_policy`'s flat relations already exist.
- The virtualization manager (vCenter, Kubernetes API server, ...) referenced by `controllers[*].host_or_ip`
  is reachable from APIC's out-of-band or in-band management network for the controller to come online after
  apply.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | VMM domain DN (`uni/vmmp-{vendor}/dom-{name}`) | application-EPG domain associations, physical/L3 domain-style bindings, downstream policy |
| `name` | VMM domain name | composition / audit |
| `controller_dns` | Map of controller key → controller DN | audits / downstream reference |
| `credential_dns` | Map of credential key → credential DN | audits / downstream reference (no secret material) |
| `vswitch_policy_dn` | vSwitch policy DN, or `null` if unset | audits / downstream reference |
| `vmm_uplink_container_dn` | Uplink container DN, or `null` if unset | audits / downstream reference |
| `uplink_policy_dns` | Map of uplink_id → uplink policy DN | audits / downstream reference |

## Provider gotchas

- `vmm_domain.name` is immutable (force-new) — a rename replaces the domain and everything under its DN
  (controllers, credentials, vSwitch policy, uplinks).
- Parent wiring is **not uniform** across this module's five child resource types: `aci_vmm_domain`,
  `aci_vmm_credential`, `aci_vmm_uplink_container`, and `aci_vmm_uplink_policy` use the current generic
  `parent_dn` attribute, while `aci_vmm_controller` and `aci_vswitch_policy` remain classic (SDKv2) resources
  that expose a resource-specific `vmm_domain_dn` attribute instead — there is no deprecated `tenant_dn` here
  (a VMM domain has no tenant), but the split between `parent_dn` and `vmm_domain_dn` is verified live and
  wired accordingly per resource.
- `aci_vmm_domain` is a migrated (plugin-framework, protocol v6) resource: `annotations` / `tags` are typed
  `{key, value}` lists and `relation_to_*` are typed nested attributes assigned with `=`. The provider also
  retains classic flat `relation_infra_rs_*` / `relation_vmm_rs_default_*` attributes from before migration;
  this module uses the migrated typed relations and leaves the classic attributes to the provider.
- `aci_vmm_controller` is a classic (SDKv2) resource: every relation is a flat `relation_vmm_rs_*` string
  holding a target DN directly, not a typed `relation_to_*` object.
- `password` on `aci_vmm_credential` is a write-only, provider-excluded-from-diff attribute — Terraform
  cannot detect an out-of-band password change; rotate it by changing the value in configuration.
- `aci_vswitch_policy` and `aci_vmm_uplink_container` are true singletons per VMM domain — their APIC RNs
  (`vswitchpolcont`, `uplinkpcont`) carry no name component. This module models both as `for_each` over a
  0-or-1-entry map derived from a nullable object input, never `count`.
- `aci_vmm_uplink_policy` requires its parent uplink container to exist; the `uplink_policies` variable
  validation enforces that `vmm_uplink_container` is set whenever `uplink_policies` is non-empty.
- `number_of_uplinks`, `uplink_id`, and the NetFlow exporter's `active_flow_time_out` / `idle_flow_time_out`
  / `sampling_rate` accept any string client-side — confirmed against the live provider schema, which
  applies no enum validator to these fields; out-of-range values are rejected by APIC at apply time, not by
  `terraform validate`.
- `validate_relation_dn` (provider default `true`) fails apply if any relation — the domain's typed
  relations, a controller's flat `relation_vmm_rs_*` DNs, or the vSwitch policy's override DNs — points at an
  object that does not exist.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_vmm_domain.this`, and every child is a
  `for_each` map keyed by a stable natural key (controller name, credential name, uplink ID) — never
  `count`.
- Per this suite's secure-by-default convention, the minimal call leaves every advanced knob at the
  provider's own computed default and only forces `false` on the narrow, off-by-default feature toggles
  (infra port groups, AVE mode, tag collection, VM-folder data retrieval, host-availability assurance) —
  nothing is enabled that the caller did not request.
- Per this suite's type-is-the-contract convention, every closed enum confirmed against the live provider
  schema is validated at plan time, and `annotations` / `tags` are accepted as `{key = value}` maps and
  converted to the provider's list shape.
- Per this suite's secrets convention, `credentials[*].password` is wrapped with `sensitive()` at the point
  of use in `main.tf` rather than marking the whole `credentials` variable sensitive, because a sensitive
  value cannot be used as a `for_each` key — this preserves per-credential addressing while still redacting
  the password from plan/apply output.
- Per this suite's scope convention, the VMM domain's parent is the VMM Provider Profile, not a tenant; this
  module takes no tenant DN and follows the DN format actually reported by the live provider schema
  (`uni/vmmp-{vendor}/dom-{name}`) rather than assuming a tenant-scoped shape.
