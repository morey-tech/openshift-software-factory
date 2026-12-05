# The reusable module owns the type and defaults for these inputs.
variable "cluster" {
  type = any
}

variable "aro" {
  type    = any
  default = {}
}

variable "operator_inputs" {
  description = "Local credential file and jump box inputs supplied by Make."
  type = object({
    pull_secret_path          = optional(string)
    jump_ssh_public_key       = optional(string)
    jump_ssh_private_key_path = optional(string)
    jump_ssh_source_prefix    = optional(string)
  })
  default = {}
}
