mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { arn = "arn:aws:iam::123456789012:user/instructor", account_id = "123456789012" }
  }
  mock_data "aws_iam_session_context" {
    defaults = { issuer_arn = "arn:aws:iam::123456789012:user/instructor" }
  }
  mock_resource "aws_s3_bucket" {
    defaults = { id = "workshop2-landing-prueba" }
  }
}

run "landing" {
  command = apply
  variables { etapa = 1 }
  assert {
    condition     = length(module.athena) == 0 && length(module.landing.particiones) == 10
    error_message = "La primera etapa debe cargar diez particiones sin Athena."
  }
}

run "athena" {
  command = apply
  variables { etapa = 2 }
  assert {
    condition     = output.bucket == run.landing.bucket && output.workgroup == "utn-workshop-lakehouse" && output.database == "ventas"
    error_message = "La segunda etapa debe conservar Landing y habilitar el catálogo y el workgroup."
  }
}

run "cuenta_compartida" {
  command = plan
  variables {
    etapa  = 2
    equipo = "azul"
  }
  assert {
    condition     = output.workgroup == "utn-workshop-lakehouse-azul" && output.database == "ventas_azul" && module.athena[0].lf_tag_key == "sensitivity_ventas_azul"
    error_message = "La base y el workgroup deben distinguir al equipo en una cuenta compartida."
  }
}

run "gobernanza_acumulativa" {
  command = plan
  variables { etapa = 5 }
  assert {
    condition     = output.database == "ventas" && output.workgroup == "utn-workshop-lakehouse" && output.workgroup_analista == "utn-workshop-lakehouse-analista"
    error_message = "Gobernanza conserva el catálogo y separa los resultados del analista."
  }
}
