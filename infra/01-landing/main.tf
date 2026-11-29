provider "aws" {}

resource "aws_s3_bucket" "landing" {
  bucket_prefix = "workshop2-landing-"
}

locals {
  archivos = fileset("${path.module}/../../data", "ventas/pedidos/**/*.csv")
}

resource "aws_s3_object" "pedido" {
  for_each     = local.archivos
  bucket       = aws_s3_bucket.landing.id
  key          = each.value
  source       = "${path.module}/../../data/${each.value}"
  source_hash  = filemd5("${path.module}/../../data/${each.value}")
  content_type = "text/csv"
}

data "aws_region" "actual" {}

output "bucket" {
  value = aws_s3_bucket.landing.id
}

output "region" {
  value = data.aws_region.actual.region
}

output "particiones" {
  value = sort(distinct([for archivo in local.archivos : trimprefix(dirname(archivo), "ventas/pedidos/")]))
}
