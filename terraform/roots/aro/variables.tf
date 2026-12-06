# The reusable module owns the type and defaults for these inputs.
variable "cluster" {
  type = any
}

variable "aro" {
  type    = any
  default = {}
}

variable "operator_inputs" {
  description = "Local bastion inputs supplied by Make."
  type = object({
    bastion_ssh_public_key       = optional(string)
    bastion_ssh_private_key_path = optional(string)
    bastion_ssh_source_cidr      = optional(string)
  })
  default = {}
}
