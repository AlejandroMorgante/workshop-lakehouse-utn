provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = { Workshop = "utn-workshop-lakehouse" }
  }
}

variable "equipo" {
  type        = string
  default     = ""
  description = "Identificador opcional para separar los equipos que comparten cuenta y región."
  validation {
    condition     = can(regex("^[a-z0-9]{0,24}$", var.equipo))
    error_message = "Usá hasta 24 letras minúsculas o dígitos para el equipo."
  }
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
  equipo      = var.equipo
  bucket      = module.landing.bucket
  particiones = module.landing.particiones
}
