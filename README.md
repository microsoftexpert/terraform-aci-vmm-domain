# 💙 Cisco ACI **VMM Domain** Terraform Module

> Manage a Cisco ACI **VMM domain** and its controllers, credentials, vSwitch policy, and uplink topology — the fabric's integration point with a virtualization manager (class `vmmDomP`, DN `uni/vmmp-{vendor}/dom-{name}`) — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-6-2E7D32)

## 🧩 Overview

This module manages an ACI VMM domain together with everything that only makes sense inside it, as one coherent, secure-by-default unit:

- 🖧 **The VMM domain** (`aci_vmm_domain.this`) — the APIC-side integration point for a virtualization manager (vCenter, Kubernetes, OpenStack, ...), addressed by the Distinguished Name `uni/vmmp-{vendor}/dom-{name}`.
- 🎛️ **Controllers** (`aci_vmm_controller.this`, `for_each`) — one or more virtualization-manager endpoints (vCenter servers, Kubernetes API servers, ...) registered under the domain.
- 🔐 **Credentials** (`aci_vmm_credential.this`, `for_each`) — the username/password pairs controllers authenticate with, bound to a controller by DN.
- 🧱 **A vSwitch policy override** (`aci_vswitch_policy.this`, singleton) — optional CDP/LACP/LLDP/MCP/MTU/STP policy overrides and NetFlow exporter targets for the domain's virtual switch.
- 🔌 **An uplink topology** (`aci_vmm_uplink_container.this` + `aci_vmm_uplink_policy.this`) — the physical uplink count and named uplinks for the virtual switch.
- 🛡️ **Off-by-default feature toggles** — infra port groups, AVE mode, tag collection, VM-folder data retrieval, and host-availability assurance all start `false`; nothing extra is enabled by the minimal call.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, plus `owner_key` / `owner_tag` and the `annotations` / `tags` key-value lists (the keystone has no `description` attribute — verified against the live schema).
- 🔑 **Scope, not credentials** — the VMM domain takes its parent VMM Provider Profile DN (`vmm_provider_dn`) as a required input; APIC authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** the VMM domain is the seam between ACI's policy model and a virtualization platform — every EPG a workload lands in resolves its VLAN/VXLAN encapsulation and port group through this domain's controllers and vSwitch policy. Getting its parentage, encapsulation mode, and controller credentials right the first time avoids a class of "endpoints not learning" and "port group not created" problems that are otherwise painful to debug after the fact.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  vmmp["uni/vmmp-{vendor} (fixed VMM Provider Profile)"]:::ext
  vmm["terraform-aci-vmm-domain (this module)"]:::this
  dom["aci_vmm_domain - class vmmDomP - DN uni/vmmp-{v}/dom-{n}"]:::keystone
  ctrlr["aci_vmm_controller - class vmmCtrlrP (for_each)"]:::keystone
  cred["aci_vmm_credential - class vmmUsrAccP (for_each)"]:::keystone
  vsw["aci_vswitch_policy - class vmmVSwitchPolicyCont (singleton)"]:::keystone
  upc["aci_vmm_uplink_container - class vmmUplinkPCont (singleton)"]:::keystone
  upp["aci_vmm_uplink_policy - class vmmUplinkP (for_each)"]:::keystone
  vlanpool["terraform-aci-vlan-pool"]:::sib
  physdom["terraform-aci-physical-domain"]:::sib
  epg["terraform-aci-application-epg"]:::sib

  vmmp -->|"vmm_provider_dn"| vmm
  vmm -->|"manages"| dom
  vmm -->|"for_each controllers"| ctrlr
  vmm -->|"for_each credentials"| cred
  vmm -->|"singleton"| vsw
  vmm -->|"singleton"| upc
  upc -->|"for_each uplink_policies"| upp
  cred -->|"relation_vmm_rs_acc (by DN)"| ctrlr
  vlanpool -->|"relation_to_vlan_pool (by DN)"| dom
  vmm -->|"id (domain DN)"| physdom
  vmm -->|"id (domain DN)"| epg

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The VMM domain sits under a fixed, vendor-scoped VMM Provider Profile (`vmm_provider_dn`) — not a tenant. It binds to a VLAN pool (and optionally an IP address pool, multicast pool, and LACP enhanced lag policy) by DN, and emits its `id` (the domain DN) for application-EPG and physical/L3 domain-style association modules to consume as their VMM-domain binding.

## 🧬 What this module builds

```mermaid
graph TD
  pdn["vmm_provider_dn (required)"]:::in
  dmi["vmm_domain object (encapsulation + relations + toggles)"]:::in
  ctl["controllers map (for_each)"]:::in
  crd["credentials map (for_each)"]:::in
  vsi["vswitch_policy object (nullable, singleton)"]:::in
  upi["vmm_uplink_container object (nullable, singleton)"]:::in
  upli["uplink_policies map (for_each)"]:::in

  this["aci_vmm_domain.this (keystone, vmmDomP)"]:::this
  ctlr["aci_vmm_controller.this (for_each, vmmCtrlrP)"]:::this
  cred["aci_vmm_credential.this (for_each, vmmUsrAccP)"]:::this
  vsw["aci_vswitch_policy.this (0..1, vmmVSwitchPolicyCont)"]:::this
  upc["aci_vmm_uplink_container.this (0..1, vmmUplinkPCont)"]:::this
  upp["aci_vmm_uplink_policy.this (for_each, vmmUplinkP)"]:::this

  oid["output: id (domain DN)"]:::out
  octl["output: controller_dns (map)"]:::out
  ocrd["output: credential_dns (map)"]:::out

  pdn --> this
  dmi --> this
  this --> ctlr
  ctl --> ctlr
  this --> cred
  crd --> cred
  this --> vsw
  vsi --> vsw
  this --> upc
  upi --> upc
  upc --> upp
  upli --> upp
  this --> oid
  ctlr --> octl
  cred --> ocrd

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_vmm_domain` | `this` | 1 (keystone) | The VMM domain / virtualization-manager integration point (`vmmDomP`). |
| `aci_vmm_controller` | `this` | 0..N (`for_each` over `controllers`) | Virtualization-manager endpoints under the domain (`vmmCtrlrP`). |
| `aci_vmm_credential` | `this` | 0..N (`for_each` over `credentials`) | Controller authentication credentials (`vmmUsrAccP`). |
| `aci_vswitch_policy` | `this` | 0..1 (`for_each` over a nullable singleton) | The domain's vSwitch policy override (`vmmVSwitchPolicyCont`). |
| `aci_vmm_uplink_container` | `this` | 0..1 (`for_each` over a nullable singleton) | The domain's uplink container (`vmmUplinkPCont`). |
| `aci_vmm_uplink_policy` | `this` | 0..N (`for_each` over `uplink_policies`) | Named uplinks under the uplink container (`vmmUplinkP`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | Under a fixed VMM Provider Profile — requires `vmm_provider_dn`, not a tenant DN. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`vmm_domain.name` is immutable.** Changing it forces replacement of the domain — and every controller, credential, vSwitch policy, and uplink under it. Treat renames as migrations.
- ⚠️ **Parent wiring is not uniform across this module's children.** `aci_vmm_domain`, `aci_vmm_credential`, `aci_vmm_uplink_container`, and `aci_vmm_uplink_policy` use the current generic `parent_dn` attribute; `aci_vmm_controller` and `aci_vswitch_policy` remain classic (SDKv2) resources with a resource-specific `vmm_domain_dn` attribute instead. There is no deprecated `tenant_dn` here — a VMM domain has no tenant — but the `parent_dn` / `vmm_domain_dn` split is real and verified live.
- ℹ️ **`aci_vmm_domain` has no `description` attribute** — unlike `aci_tenant` / `aci_bridge_domain`, the live schema exposes `annotation`, `name_alias`, `owner_key`, `owner_tag`, and `annotations`/`tags`, but not `description`. `aci_vmm_credential` does have `description`.
- ℹ️ **`aci_vmm_domain` is migrated (plugin-framework, protocol v6).** `annotations`/`tags` are typed `{key, value}` lists and `relation_to_ip_address_pool` / `relation_to_lacp_enhanced_lag_policy` / `relation_to_multicast_pool` / `relation_to_vlan_pool` are typed nested attributes taking a `target_dn` (these targets live outside the tenant/VMM-domain hierarchy, so — unlike a bridge domain's `relation_to_vrf` — there is no "by name" shorthand). The provider also retains classic flat `relation_infra_rs_*` / `relation_vmm_rs_default_*` attributes; this module uses the migrated typed relations and leaves the classic attributes alone.
- ℹ️ **`aci_vmm_controller` is classic (SDKv2).** Every relation (`relation_vmm_rs_acc`, `relation_vmm_rs_mgmt_e_pg`, ...) is a flat string holding a target DN directly.
- 🔒 **`password` on `aci_vmm_credential` is write-only.** The provider excludes it from the resource's own lifecycle diffing, so Terraform cannot detect an out-of-band password change — rotate it by changing the configuration value. This module wraps it with `sensitive()` at the point of use rather than marking the whole `credentials` variable sensitive, because a sensitive value cannot be used as a `for_each` key.
- ⚠️ **`aci_vswitch_policy` and `aci_vmm_uplink_container` are true singletons.** Their APIC RNs (`vswitchpolcont`, `uplinkpcont`) carry no name component — at most one exists per domain. This module models both as `for_each` over a 0-or-1-entry map derived from a nullable object, never `count`.
- ⚠️ **`uplink_policies` requires `vmm_uplink_container` to be set.** An uplink policy's parent is the uplink container; a variable validation enforces this at plan time.
- ℹ️ **Several numeric-looking fields have no client-side enum validator** — confirmed live: `number_of_uplinks`, `uplink_id`, and the NetFlow exporter's `active_flow_time_out` / `idle_flow_time_out` / `sampling_rate` all accept any string at `terraform validate` time; out-of-range values are rejected by APIC only at apply.
- ⚠️ **`validate_relation_dn`** (provider default `true`) fails apply if a typed relation, a controller's flat `relation_vmm_rs_*` DN, or a vSwitch policy override DN points at an object that does not exist.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify the VMM domain, controllers, credentials, vSwitch policy, and uplinks:** the `admin` role (or a custom role with write privilege over VMM domain profiles / access policies), scoped to the `all` security domain. VMM domain administration is a fabric-infrastructure action, not tenant-scoped.
- **Referenced VLAN pool, multicast pool, IP address pool, LACP enhanced lag policy, and interface policies:** **read** privilege on each object named by DN in the typed and flat relations.

The module never sees a credential for the APIC itself — authentication is a provider/caller concern supplied out of band (e.g. `ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth). Virtualization-manager credentials (`credentials[*].password`) are a distinct, in-scope concept this module does manage — see the Design Principles table.

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the provider configured and authenticated by the caller. In production, set `insecure = false` with proper CA trust.
- The parent VMM Provider Profile for the chosen vendor exists (fixed, ships with APIC — e.g. `uni/vmmp-VMware`).
- APIC's Global AES passphrase encryption is enabled — controller credentials cannot be stored until it is configured.
- Any VLAN pool, multicast pool, IP address pool, or LACP enhanced lag policy referenced by the domain's typed relations already exists.
- Any interface policies referenced by `vswitch_policy`'s flat relations already exist.
- The virtualization manager (vCenter, Kubernetes API server, ...) named by `controllers[*].host_or_ip` is reachable from APIC's management network for the controller to come online after apply.

## 📁 Module Structure

```
terraform-aci-vmm-domain/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # vmm_provider_dn + vmm_domain object + controllers/credentials/vswitch_policy/vmm_uplink_container/uplink_policies
├── main.tf          # aci_vmm_domain.this (keystone) + 5 child resources (for_each / 0-or-1 for_each)
├── outputs.tf       # id (the domain DN) first, then name and child reference maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }
}

output "vmm_domain_dn" {
  value = module.vmm_domain.id # pass this to an application-EPG's domain association
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `vmm_provider_dn` | string (DN) | fixed APIC system object (`uni/vmmp-{vendor}`) |
| `vmm_domain` | `object({...})` | caller (name + encapsulation posture + metadata tail + typed relations) |
| `controllers` | `map(object({...}))` | caller |
| `credentials` | `map(object({...}))` | caller |
| `vswitch_policy` | `object({...})` | caller |
| `vmm_uplink_container` | `object({...})` | caller |
| `uplink_policies` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | VMM domain DN (`uni/vmmp-{vendor}/dom-{name}`) — primary reference | application-EPG domain associations, physical/L3 domain-style bindings |
| `name` | VMM domain name | composition / audit |
| `controller_dns` | Map of controller key → controller DN | audits / downstream reference |
| `credential_dns` | Map of credential key → credential DN | audits / downstream reference |
| `vswitch_policy_dn` | vSwitch policy DN, or `null` if unset | audits / downstream reference |
| `vmm_uplink_container_dn` | Uplink container DN, or `null` if unset | audits / downstream reference |
| `uplink_policy_dns` | Map of uplink_id → uplink policy DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a VMM domain with secure defaults</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }
}
```

> 💡 The minimal call creates only the domain. `annotation` is preserved as `orchestrator:terraform`, every advanced knob is left at the provider's own computed default, and every off-by-default toggle (infra port groups, AVE mode, tag collection, VM-folder data retrieval, host-availability assurance) stays `false`.
</details>

<details><summary><strong>2 · A VLAN pool binding</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain = {
    name = "prod-vds"
    relation_to_vlan_pool = { target_dn = "uni/infra/vlanns-[prod-vmm-vlans]-static" }
  }
}
```

> ⚠️ The referenced VLAN pool must already exist — the provider's `validate_relation_dn` check fails the apply otherwise. VLAN pools are fabric-scoped objects outside the tenant hierarchy, so this relation takes a DN, not a name.
</details>

<details><summary><strong>3 · Explicit VLAN encapsulation mode</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain = {
    name                        = "prod-vds"
    default_encapsulation_mode  = "vlan"
    encapsulation_mode          = "vlan"
  }
}
```

> ℹ️ `default_encapsulation_mode` and `encapsulation_mode` default to `null` (provider computed). Set them explicitly when a design requires VLAN rather than VXLAN encapsulation on the virtual switch.
</details>

<details><summary><strong>4 · A single controller</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }

  controllers = {
    "vcenter-01" = {
      host_or_ip     = "vcenter-01.example.com"
      root_cont_name = "prod-datacenter"
    }
  }
}
```

> 💡 `controllers` is a map keyed by a stable natural key — the controller name — so adding a second controller later never disturbs this one's address in state.
</details>

<details><summary><strong>5 · A controller bound to a credential</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }

  credentials = {
    "vcenter-svc" = {
      username = "svc-aci@vsphere.local"
      password = var.vcenter_password # supply out of band, e.g. from a secrets-manager data source
    }
  }

  controllers = {
    "vcenter-01" = {
      host_or_ip           = "vcenter-01.example.com"
      root_cont_name       = "prod-datacenter"
      relation_vmm_rs_acc  = module.vmm_domain.credential_dns["vcenter-svc"]
    }
  }
}
```

> 🔒 `credentials[*].password` is wrapped with `sensitive()` before being passed to the provider, so it is redacted from plan/apply output. Prefer sourcing it from a secrets manager rather than a literal in configuration. Note the self-reference here is illustrative — in practice, wire `relation_vmm_rs_acc` from a `credentials` key computed in the same call (e.g. a local), since a module cannot reference its own output as an input.
</details>

<details><summary><strong>6 · Multiple controllers for HA / multi-site vCenter</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }

  controllers = {
    "vcenter-dc1" = { host_or_ip = "vcenter-dc1.example.com", root_cont_name = "dc1" }
    "vcenter-dc2" = { host_or_ip = "vcenter-dc2.example.com", root_cont_name = "dc2" }
  }
}
```

> ℹ️ Each map entry becomes its own `aci_vmm_controller` resource under the domain via `for_each` — order-independent, and safe to add or remove entries without touching the others.
</details>

<details><summary><strong>7 · Enabling AVE mode (Cisco ACI Virtual Edge)</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain = {
    name             = "ave-domain"
    enable_ave_mode  = true
    ave_time_out     = 300
    delimiter        = "|"
  }
}
```

> ⚠️ `enable_ave_mode` is `false` by default — this suite treats AVE as an opt-in feature. Enabling it activates AVE-specific fields (`arp_learning`, `ave_time_out`, `delimiter`) that are otherwise inert.
</details>

<details><summary><strong>8 · A vSwitch policy override with interface-policy relations</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }

  vswitch_policy = {
    relation_vmm_rs_vswitch_override_cdp_if_pol  = "uni/infra/cdpIfP-cdp-enabled"
    relation_vmm_rs_vswitch_override_lldp_if_pol = "uni/infra/lldpIfP-lldp-enabled"
    relation_vmm_rs_vswitch_override_lacp_pol    = "uni/infra/lacplagp-lacp-active"
  }
}
```

> ⚠️ Each override DN must reference an existing interface policy — `validate_relation_dn` fails the apply otherwise. `vswitch_policy` defaults to `null` (no override managed).
</details>

<details><summary><strong>9 · A vSwitch policy with a NetFlow exporter</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }

  vswitch_policy = {
    exporter_policies = {
      "flow-collector" = {
        target_dn            = "uni/tn-core-prod/exporter-flow-collector"
        active_flow_time_out = 60
        idle_flow_time_out   = 15
        sampling_rate         = 0
      }
    }
  }
}
```

> ℹ️ `exporter_policies` is keyed by a stable natural key (here, a descriptive exporter label) and rendered as `dynamic` `relation_vmm_rs_vswitch_exporter_pol` blocks. The numeric fields have no client-side enum validator — APIC enforces valid ranges at apply time.
</details>

<details><summary><strong>10 · An uplink topology (container + named uplinks)</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = { name = "prod-vds" }

  vmm_uplink_container = { number_of_uplinks = 2 }

  uplink_policies = {
    "1" = { uplink_name = "uplink-1" }
    "2" = { uplink_name = "uplink-2" }
  }
}
```

> ⚠️ `uplink_policies` requires `vmm_uplink_container` to be set — an uplink policy cannot exist without its parent container. The variable validation catches a mismatch at plan time.
</details>

<details><summary><strong>11 · User metadata via the annotations and tags lists</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain = {
    name = "prod-vds"
    annotations = {
      "cost-center" = "CC-4021"
      "environment" = "production"
    }
    tags = {
      "tier" = "gold"
    }
  }
}
```

> ℹ️ `annotations` and `tags` are given as ergonomic `{ key = value }` maps and rendered as the ACI `tagAnnotation` / `tagTag` `{key, value}` lists.
</details>

<details><summary><strong>12 · Read-only access mode for a monitoring-focused domain</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain = {
    name        = "readonly-vds"
    access_mode = "read-only"
  }
}
```

> ℹ️ `access_mode` (`read-only` | `read-write`) controls whether APIC pushes configuration to the virtual switch or only observes it. Leave it `null` to inherit the provider's own default (`read-write`).
</details>

<details><summary><strong>13 · Ownership and correlation keys</strong></summary>

```hcl
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain = {
    name      = "prod-vds"
    owner_key = "cmdb-7734"
    owner_tag = "provisioned-by-network-automation"
  }
}
```

> ℹ️ `owner_key` / `owner_tag` let external systems correlate this domain with their own records — neither carries security posture.
</details>

<details><summary><strong>14 · Many VMM domains from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  vmm_domains = {
    "prod-vds" = { name = "prod-vds" }
    "dev-vds"  = { name = "dev-vds" }
  }
}

module "vmm_domains" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"
  for_each = local.vmm_domains

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain      = each.value
}

output "vmm_domain_dns" {
  value = { for k, m in module.vmm_domains : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` at the caller level to manage a fleet of VMM domains from a single, auditable map.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — VMM domain → application EPG</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) This module: a VMM domain with a controller, a bound credential, and a VLAN pool relation.
module "vmm_domain" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vmm-domain.git?ref=v1.0.0"

  vmm_provider_dn = "uni/vmmp-VMware"
  vmm_domain = {
    name                  = "prod-vds"
    relation_to_vlan_pool = { target_dn = "uni/infra/vlanns-[prod-vmm-vlans]-static" }
  }

  credentials = {
    "vcenter-svc" = { username = "svc-aci@vsphere.local", password = var.vcenter_password }
  }

  controllers = {
    "vcenter-01" = { host_or_ip = "vcenter-01.example.com", root_cont_name = "prod-datacenter" }
  }
}

# 2) The tenant + application profile + EPG that binds to this VMM domain.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod" }
}

module "ap" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-application-profile.git?ref=v1.0.0"
  tenant_dn           = module.tenant.id
  application_profile = { name = "payments" }
}

module "epg" {
  source                 = "git::https://github.com/microsoftexpert/terraform-aci-application-epg.git?ref=v1.0.0"
  application_profile_dn = module.ap.id
  application_epg        = { name = "payments-web" }
  # the EPG's VMM-domain association module input consumes module.vmm_domain.id
}

output "vmm_domain_dn" { value = module.vmm_domain.id }
```

> 🏗️ One VMM domain in; a workload-ready virtualization integration out — the application EPG's domain association binds to it purely by consuming `module.vmm_domain.id`. This module is the anchor between ACI's policy model and the virtualization platform every VM-based workload runs on.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `vmm_provider_dn` | `string` | ✅ | — | Parent VMM Provider Profile DN (`uni/vmmp-{vendor}`); wired to the domain's `parent_dn`. |
| `vmm_domain` | `object({...})` | ✅ | — | The VMM domain: name, encapsulation/switch posture, metadata tail, and typed relations. |
| `controllers` | `map(object({...}))` | ➖ | `{}` | Controllers under the domain, keyed by controller name. |
| `credentials` | `map(object({...}))` | ➖ | `{}` | Credentials under the domain, keyed by credential name. |
| `vswitch_policy` | `object({...})` | ➖ | `null` | The domain's vSwitch policy override (singleton). |
| `vmm_uplink_container` | `object({...})` | ➖ | `null` | The domain's uplink container (singleton). |
| `uplink_policies` | `map(object({...}))` | ➖ | `{}` | Named uplinks under the uplink container, keyed by `uplink_id`. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "vmm_provider_dn" {
  type = string
  # validation: must match ^uni/vmmp-[a-zA-Z0-9_.:-]+$ (a VMM provider DN)
}

variable "vmm_domain" {
  type = object({
    name = string # REQUIRED, immutable (force-new), 1-64 chars

    default_encapsulation_mode       = optional(string, null) # unspecified | vlan | vxlan
    encapsulation_mode                = optional(string, null) # ivxlan | unknown | vlan | vxlan
    switch_type                       = optional(string, null) # cf | default | k8s | n1kv | nsx | nutanix_pc | nutanix_pe | openshift | ovs | rancher | rhev | unknown
    custom_switch_name                = optional(string, null)
    switching_enforcement_preference = optional(string, null) # hw | sw | unknown
    access_mode                       = optional(string, null) # read-only | read-write
    delimiter                         = optional(string, null)

    arp_learning = optional(string, null) # 0x0 | 0x1 | disabled | enabled
    ave_time_out = optional(number, null)

    endpoint_data_path_verification = optional(string, null) # epDpVerify | none
    endpoint_inventory_type          = optional(string, null) # none | on-link
    endpoint_retention_time          = optional(number, null)
    multicast_address                = optional(string, null)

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
  # validations: name length/charset; every enum field allows null or its closed set
}

variable "controllers" {
  type = map(object({
    host_or_ip     = string # REQUIRED, create-only
    root_cont_name = string # REQUIRED
    mode                = optional(string, null)
    stats_mode          = optional(string, null)
    scope               = optional(string, null)
    vxlan_depl_pref     = optional(string, null)
    inventory_trig_st   = optional(string, null)
    dvs_version         = optional(string, null)
    n1kv_stats_mode     = optional(string, null)
    port                = optional(number, null)
    annotation          = optional(string, "orchestrator:terraform")
    name_alias          = optional(string, null)
    relation_vmm_rs_acc             = optional(string, null)
    relation_vmm_rs_ctrlr_p_mon_pol = optional(string, null)
    relation_vmm_rs_mcast_addr_ns   = optional(string, null)
    relation_vmm_rs_mgmt_e_pg       = optional(string, null)
    relation_vmm_rs_vxlan_ns        = optional(string, null)
    relation_vmm_rs_to_ext_dev_mgr  = optional(list(string), [])
  }))
  default = {}
}

variable "credentials" {
  type = map(object({
    username    = optional(string, null)
    password    = optional(string, null) # wrapped with sensitive() in main.tf
    description = optional(string, null)
    name_alias  = optional(string, null)
    annotation  = optional(string, "orchestrator:terraform")
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}
}

variable "vswitch_policy" {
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
  type = object({
    number_of_uplinks = number # REQUIRED, >= 1
    annotation        = optional(string, "orchestrator:terraform")
    name_alias        = optional(string, null)
    annotations       = optional(map(string), {})
    tags              = optional(map(string), {})
  })
  default = null
}

variable "uplink_policies" {
  type = map(object({
    uplink_name = string # REQUIRED
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  }))
  default = {}
  # validation: non-empty requires vmm_uplink_container != null
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | VMM domain Distinguished Name (`uni/vmmp-{vendor}/dom-{name}`) | Primary cross-module reference. |
| `name` | VMM domain name | For composition / audit. |
| `controller_dns` | Map of controller key → controller DN | For downstream reference / audit. |
| `credential_dns` | Map of credential key → credential DN | Contains no secret material — only DNs. |
| `vswitch_policy_dn` | vSwitch policy DN | `null` when `vswitch_policy` is unset. |
| `vmm_uplink_container_dn` | Uplink container DN | `null` when `vmm_uplink_container` is unset. |
| `uplink_policy_dns` | Map of uplink_id → uplink policy DN | For downstream reference / audit. |

## 🧠 Architecture Notes

- **One keystone, five children.** `aci_vmm_domain.this` is the keystone; `aci_vmm_controller.this` and `aci_vmm_credential.this` are `for_each` maps; `aci_vswitch_policy.this` and `aci_vmm_uplink_container.this` are singletons modeled with the same `for_each` mechanism over a 0-or-1-entry map (never `count`); `aci_vmm_uplink_policy.this` is a `for_each` map parented under the uplink container.
- **Mixed parent-wiring, confirmed live.** `aci_vmm_domain`, `aci_vmm_credential`, `aci_vmm_uplink_container`, and `aci_vmm_uplink_policy` are wired through the generic `parent_dn` attribute; `aci_vmm_controller` and `aci_vswitch_policy` remain classic resources with a resource-specific `vmm_domain_dn` attribute. Both conventions coexist in the live provider schema for this module's resource family.
- **Migrated keystone, classic controller.** `aci_vmm_domain` carries typed `relation_to_*` attributes taking a `target_dn` (fabric-scoped pools live outside the tenant/VMM-domain hierarchy, so there is no "by name" shorthand the way a bridge domain's `relation_to_vrf` has). `aci_vmm_controller` remains classic: every relation is a flat `relation_vmm_rs_*` string DN.
- **Password handled without blocking `for_each`.** `credentials[*].password` is wrapped with `sensitive()` in `main.tf` rather than the variable being declared `sensitive = true`, because Terraform forbids a sensitive value as a `for_each` key — and `credentials` is keyed by credential name.
- **Numeric fields surfaced as `number`.** `ave_time_out`, `endpoint_retention_time`, `port`, `number_of_uplinks`, and the NetFlow exporter's timeout/sampling fields are exposed as Terraform `number` for ergonomics and rendered to the provider's string form with `tostring()` — confirmed live that none of these carry a client-side enum validator.
- **Null-when-empty for lists.** `annotations` / `tags` are passed as `null` (not an empty list) when the caller supplies none, on every resource that exposes them, so the module never fights provider-computed state.
- **Secure by default.** The minimal call leaves every advanced encapsulation/switch/endpoint-learning knob at the provider's own computed default, and forces `false` on every off-by-default feature toggle (infra port groups, AVE mode, tag collection, VM-folder data retrieval, host-availability assurance) — nothing extra is enabled by omission.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `vmm_domain.configure_infra_port_groups` | `false` — no virtual-APIC port groups created | Set `true` when the domain requires virtual-APIC infrastructure port groups. |
| `vmm_domain.enable_ave_mode` | `false` — Cisco ACI Virtual Edge stays off | Set `true` to opt into AVE, then configure `arp_learning` / `ave_time_out` / `delimiter`. |
| `vmm_domain.enable_tag_collection` | `false` — no VM tag data retrieved | Set `true` where VM-tag-based EPG assignment or reporting needs the data. |
| `vmm_domain.enable_vm_folder_data_retrieval` | `false` — no VM folder data retrieved | Set `true` where folder-based EPG assignment or reporting needs the data. |
| `vmm_domain.host_availability_assurance` | `false` — no vSphere Proactive HA provider object created | Set `true` to opt into host-availability assurance. |
| `vmm_domain.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| `annotations` / `tags` (all resources) | `{}` — no user metadata, no spurious diffs | Populate the maps explicitly. |
| `relation_to_*` (domain) | `null` — no relation forced | Set explicitly to bind a VLAN pool, IP address pool, multicast pool, or LACP policy. |
| `vswitch_policy` / `vmm_uplink_container` | `null` — neither singleton is created | Set the object explicitly to opt into a vSwitch override or an uplink topology. |
| `credentials[*].password` | Never logged in plan/apply output | Wrapped with `sensitive()` at the point of use; prefer sourcing it from a secrets manager. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves all seven object/map types, runs the name/enum/cross-variable validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of the domain's typed relations, a controller's flat `relation_vmm_rs_*` DNs, and the vSwitch policy's override DNs (server-side `validate_relation_dn`); APIC-side range checks on `number_of_uplinks` / NetFlow timeout and sampling fields; actual controller connectivity to the virtualization manager; and the computed DNs returned as `id` / the child DN maps.

## 💬 Example Output

```text
$ terraform output
id                       = "uni/vmmp-VMware/dom-prod-vds"
name                     = "prod-vds"
controller_dns           = {
  "vcenter-01" = "uni/vmmp-VMware/dom-prod-vds/ctrlr-vcenter-01"
}
credential_dns           = {
  "vcenter-svc" = "uni/vmmp-VMware/dom-prod-vds/usracc-vcenter-svc"
}
vswitch_policy_dn        = null
vmm_uplink_container_dn  = "uni/vmmp-VMware/dom-prod-vds/uplinkpcont"
uplink_policy_dns        = {
  "1" = "uni/vmmp-VMware/dom-prod-vds/uplinkpcont/uplinkp-1"
  "2" = "uni/vmmp-VMware/dom-prod-vds/uplinkpcont/uplinkp-2"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `vmm_domain.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `vmm_domain.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| Changing `vmm_domain.name` wants to destroy/recreate the domain | `name` is immutable (force-new) | Treat a rename as a migration; expect controllers, credentials, and uplinks to be replaced too. |
| `... must be null or one of: ...` (enum error) | A posture field is outside its closed enum | Use `null` or one of the documented values for that field. |
| `uplink_policies requires vmm_uplink_container to be set` | An uplink policy was declared without its parent container | Set `vmm_uplink_container` alongside any non-empty `uplink_policies`. |
| Apply fails validating a `relation_to_*` / `relation_vmm_rs_*` / vSwitch override DN | The referenced object does not exist yet | Create the referenced object first (or in the same apply); do not disable `validate_relation_dn`. |
| Controller shows "unknown"/never comes online after apply | APIC cannot reach `controllers[*].host_or_ip`, or the credential is wrong | Confirm network reachability and that `relation_vmm_rs_acc` points at a valid, correctly-scoped credential. |
| Credential apply succeeds but authentication still fails against vCenter | `password` drift is not tracked by Terraform (write-only, excluded from diffing) | Update the `password` value in configuration to force a change; verify the account is not locked in vCenter. |
| `Post ... 401` / authentication error (against APIC) | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_vmm_domain`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vmm_domain)
- Cisco ACI provider — [`aci_vmm_controller`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vmm_controller)
- Cisco ACI provider — [`aci_vmm_credential`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vmm_credential)
- Cisco ACI provider — [`aci_vswitch_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vswitch_policy)
- Cisco ACI provider — [`aci_vmm_uplink_container`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vmm_uplink_container)
- Cisco ACI provider — [`aci_vmm_uplink_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vmm_uplink_policy)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `vmmDomP`, `vmmCtrlrP`, `vmmUsrAccP`, `vmmVSwitchPolicyCont`, `vmmUplinkPCont`, `vmmUplinkP`.
- Sibling modules: `terraform-aci-vlan-pool`, `terraform-aci-physical-domain`, `terraform-aci-attachable-access-entity-profile`, `terraform-aci-application-epg`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
