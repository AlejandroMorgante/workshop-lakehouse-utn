mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { arn = "arn:aws:iam::123456789012:user/instructor", account_id = "123456789012" }
  }
  mock_data "aws_iam_session_context" {
    defaults = { issuer_arn = "arn:aws:iam::123456789012:user/instructor" }
  }
}

variables {
  bucket    = "utn-bucket-prueba"
  database  = "ventas"
  workgroup = "utn-workshop-lakehouse"
}

run "antes" {
  command = plan
  module { source = "./05-gobierno" }
  variables { autorizar_gold = false }
  assert {
    condition     = length(aws_lakeformation_permissions.gold) == 0 && !aws_lakeformation_resource.modelos.hybrid_access_enabled
    error_message = "Antes del grant no debe haber SELECT ni modo híbrido."
  }
}

run "despues" {
  command = plan
  module { source = "./05-gobierno" }
  variables { autorizar_gold = true }
  assert {
    condition     = toset(keys(aws_lakeformation_permissions.gold)) == toset(["fct_ventas", "dim_cliente", "dim_producto", "dim_fecha"]) && alltrue([for grant in aws_lakeformation_permissions.gold : grant.permissions == toset(["SELECT"])])
    error_message = "Solo las cuatro Gold deben tener SELECT."
  }
}
