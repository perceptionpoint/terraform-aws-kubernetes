variable "eks_properties" { type = object({
        name = string
        version = string
        node_security_group_name = string
        extra_cluster_security_group_ids = list(string)
        cluster_role_name = string
})}
variable "vpc_id" {}
variable "eks_cluster_api_allowed_cidr_blocks" {
        type = map(string)
        default = {}
}
variable "eks_node_allowed_cidr_blocks" {
        type = map(string)
        default = {}
}
variable "eks_subnet_ids" { type = list(string) }
variable "node_iam_role_name" {}
variable "node_iam_role_extra_policies" {
  type = map(string)
  default = {}
}
variable "core_addon_properties" {
  default = {}
  type = map(object({
    addon_version = optional(string)
    configuration_values = optional(map(any), {})
  }))
}
variable "core_node_group_properties" {
  type = map(object({
    subnet_ids = list(string)
    tags = optional(map(string), {})
    instance_requirements = optional(object({
      allowed_instance_types = optional(list(string))
      allowed_instance_sizes = optional(list(string))
    }), { allowed_instance_types = null, allowed_instance_sizes = null })
    user_data_suffix = optional(string, "")
  }))
}
variable "extra_node_group_properties" {
  # type spec is in the inner module eks_node_group.node_group_properties
  default = {}
}
variable "node_metadata_hop_limit" {
  description = "1 stops pods that are not on the host network from getting an instance metadata token"
  type = number
  default = 2
}
variable "enable_karpenter_creation" {
  type = bool
  default = true
}
variable "karpenter_role_name_extension" {
  type = string
  default = ""
}
variable "karpenter_enable_v1_permissions" {
  description = "Attach the Karpenter v1 controller policy alongside the v0.33-v0.37 one (needed before upgrading the controller to v1.x)"
  type = bool
  default = false
}
variable "kubeconfig" {
  type = object({
    metadata_output_file = optional(string)
    cluster_aliases = optional(list(object({
      context_name = string
      namespace = optional(string)
      user_name = optional(string)
    })), [])
    aws_profile = optional(string)
  })
}
variable "describe_eks_endpoints_assuming_account_id" {
  type = string
  default = null
}
variable "eks_access_policy_associations" {
  type = map(object({
    policy_names = optional(list(string), [])
    principal_type = optional(string, "role")
    principal_arn = optional(string)
    principal_name_pattern = optional(string)
    access_scope_type = optional(string)
    access_scope_namespaces = optional(list(string))
    access_entry_type = optional(string, "STANDARD")
  }))
  default = {}
}
