module "aro" {
  source  = "../../modules/aro"
  cluster = merge(var.cluster, { for name, value in var.operator_inputs : name => value if value != null })
  aro     = var.aro
}
