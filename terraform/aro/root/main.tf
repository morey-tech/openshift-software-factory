module "aro" {
  source  = "../../modules/aro"
  cluster = var.cluster
  aro     = merge(var.aro, { for name, value in var.operator_inputs : name => value if value != null })
}
