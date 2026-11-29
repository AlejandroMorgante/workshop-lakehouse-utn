provider "aws" {
  region = "us-east-1"
}

variable "etapa" {
  type        = number
  description = "Etapa acumulativa del taller: 1 para landing, 2 para landing y Athena."
  validation {
    condition     = contains([1, 2], var.etapa)
    error_message = "Elegí la etapa 1 o 2."
  }
}

module "landing" {
  source = "./01-landing"
}

module "athena" {
  source      = "./02-athena"
  count       = var.etapa == 2 ? 1 : 0
  bucket      = module.landing.bucket
  particiones = module.landing.particiones
}
