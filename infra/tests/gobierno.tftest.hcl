mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { arn = "arn:aws:iam::123456789012:user/instructor", account_id = "123456789012" }
  }
  mock_data "aws_iam_session_context" {
    defaults = { issuer_arn = "arn:aws:iam::123456789012:user/instructor" }
  }
}

variables {
  bucket     = "utn-bucket-prueba"
  database   = "ventas"
  lf_tag_key = "sensitivity_ventas"
  workgroup  = "utn-workshop-lakehouse"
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
    condition     = aws_lakeformation_permissions.gold[0].permissions == toset(["SELECT"]) && one(aws_lakeformation_permissions.gold[0].lf_tag_policy[0].expression).values == toset(["public"]) && one(aws_lakeformation_permissions.gold[0].lf_tag_policy[0].expression).key == var.lf_tag_key
    error_message = "SELECT requiere el LF-Tag public del equipo."
  }
}
