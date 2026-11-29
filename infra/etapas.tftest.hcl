mock_provider "aws" {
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
    condition     = output.bucket == run.landing.bucket && output.workgroup != null && output.database != null
    error_message = "La segunda etapa debe conservar Landing y habilitar el catálogo y el workgroup."
  }
}
