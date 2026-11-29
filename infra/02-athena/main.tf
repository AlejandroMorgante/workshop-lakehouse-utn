data "terraform_remote_state" "landing" {
  backend = "local"
  config = {
    path = "${path.module}/../01-landing/terraform.tfstate"
  }
}

locals {
  landing = data.terraform_remote_state.landing.outputs
  raiz    = "s3://${local.landing.bucket}/ventas/pedidos"
  sufijo  = trimprefix(local.landing.bucket, "workshop2-landing-")
}

provider "aws" {
  region = local.landing.region
}

resource "aws_s3_bucket" "consultas" {
  bucket_prefix = "workshop2-consultas-"
}

resource "aws_athena_workgroup" "taller" {
  name = "pedidos-${local.sufijo}"
  configuration {
    engine_version {
      selected_engine_version = "Athena engine version 3"
    }
    result_configuration {
      output_location = "s3://${aws_s3_bucket.consultas.id}/resultados/"
    }
  }
}

resource "aws_glue_catalog_database" "ventas" {
  name = "ventas_${local.sufijo}"
}

resource "aws_glue_catalog_table" "pedidos" {
  database_name = aws_glue_catalog_database.ventas.name
  name          = "pedidos"
  table_type    = "EXTERNAL_TABLE"
  parameters    = { EXTERNAL = "TRUE", classification = "csv" }
  dynamic "partition_keys" {
    for_each = ["anio", "mes", "dia"]
    content {
      name = partition_keys.value
      type = "string"
    }
  }
  storage_descriptor {
    location      = "${local.raiz}/"
    input_format  = "org.apache.hadoop.mapred.TextInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat"
    dynamic "columns" {
      for_each = ["op", "pedido_id", "cliente_id", "estado"]
      content {
        name = columns.value
        type = "string"
      }
    }
    ser_de_info {
      serialization_library = "org.apache.hadoop.hive.serde2.lazy.LazySimpleSerDe"
      parameters            = { "field.delim" = "," }
    }
  }
}

resource "aws_glue_partition" "entrega" {
  for_each         = toset(local.landing.particiones)
  database_name    = aws_glue_catalog_table.pedidos.database_name
  table_name       = aws_glue_catalog_table.pedidos.name
  partition_values = split("/", each.key)
  storage_descriptor {
    location      = "${local.raiz}/${each.key}/"
    input_format  = aws_glue_catalog_table.pedidos.storage_descriptor[0].input_format
    output_format = aws_glue_catalog_table.pedidos.storage_descriptor[0].output_format
    dynamic "columns" {
      for_each = aws_glue_catalog_table.pedidos.storage_descriptor[0].columns
      content {
        name = columns.value.name
        type = columns.value.type
      }
    }
    ser_de_info {
      serialization_library = aws_glue_catalog_table.pedidos.storage_descriptor[0].ser_de_info[0].serialization_library
      parameters            = { "field.delim" = "," }
    }
  }
}

output "workgroup" {
  value = aws_athena_workgroup.taller.name
}

output "database" {
  value = aws_glue_catalog_database.ventas.name
}

output "bucket_consultas" {
  value = aws_s3_bucket.consultas.id
}
