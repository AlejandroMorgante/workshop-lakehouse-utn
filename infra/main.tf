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
  description = "Etapa acumulativa del taller: 1 para landing, 2 para Athena y 5 para gobernanza después de construir Gold."
  validation {
    condition     = contains([1, 2, 5], var.etapa)
    error_message = "Elegí la etapa 1, 2 o 5."
  }
}

module "landing" {
  source = "./01-landing"
}

module "athena" {
  source      = "./02-athena"
  count       = var.etapa >= 2 ? 1 : 0
  equipo      = var.equipo
  bucket      = module.landing.bucket
  particiones = module.landing.particiones
}

variable "autorizar_gold" {
  type        = bool
  default     = false
  description = "En la etapa 5, concede SELECT al analista sobre las tablas clasificadas public del equipo."
}

module "gobierno" {
  source         = "./05-gobierno"
  count          = var.etapa == 5 ? 1 : 0
  bucket         = module.athena[0].bucket_consultas
  database       = module.athena[0].database
  workgroup      = module.athena[0].workgroup
  lf_tag_key     = module.athena[0].lf_tag_key
  autorizar_gold = var.autorizar_gold
}
