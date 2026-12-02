variable "autorizar_gold" { type = bool }
variable "lf_tag_key" { type = string }
variable "bucket" { type = string }
variable "database" { type = string }
variable "workgroup" { type = string }

data "aws_caller_identity" "actual" {}

data "aws_iam_session_context" "constructor" {
  arn = data.aws_caller_identity.actual.arn
}

locals {
  bucket     = "arn:aws:s3:::${var.bucket}"
  modelos    = "${local.bucket}/modelos"
  resultados = "resultados-analista"
  catalogo   = "arn:aws:glue:us-east-1:${data.aws_caller_identity.actual.account_id}"
}

resource "aws_iam_role" "analista" {
  name = "analista-${var.database}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow", Action = "sts:AssumeRole",
      Principal = { AWS = data.aws_iam_session_context.constructor.issuer_arn }
    }]
  })
  lifecycle {
    precondition {
      condition     = can(regex("^arn:aws:iam::[0-9]{12}:(role|user)/", data.aws_iam_session_context.constructor.issuer_arn))
      error_message = "Aplicá con un rol o usuario IAM del taller para limitar la confianza del analista a esa identidad."
    }
  }
}

resource "aws_athena_workgroup" "analista" {
  name          = "${var.workgroup}-analista"
  force_destroy = true
  configuration {
    enforce_workgroup_configuration = true
    engine_version { selected_engine_version = "Athena engine version 3" }
    result_configuration { output_location = "s3://${var.bucket}/${local.resultados}/" }
  }
}

resource "aws_iam_role_policy" "consultar" {
  name = "consultar-gold"
  role = aws_iam_role.analista.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["athena:StartQueryExecution", "athena:GetQueryExecution", "athena:GetQueryResults", "athena:GetWorkGroup", "athena:StopQueryExecution"], Resource = aws_athena_workgroup.analista.arn },
      { Effect = "Allow", Action = ["glue:GetDatabase", "glue:GetTable", "glue:GetPartitions"], Resource = ["${local.catalogo}:catalog", "${local.catalogo}:database/${var.database}", "${local.catalogo}:table/${var.database}/*"] },
      { Effect = "Allow", Action = "lakeformation:GetDataAccess", Resource = "*" },
      { Effect = "Allow", Action = ["s3:GetBucketLocation", "s3:ListBucketMultipartUploads"], Resource = local.bucket },
      { Effect = "Allow", Action = "s3:ListBucket", Resource = local.bucket, Condition = { StringLike = { "s3:prefix" = [local.resultados, "${local.resultados}/*"] } } },
      { Effect = "Allow", Action = ["s3:GetObject", "s3:PutObject", "s3:AbortMultipartUpload", "s3:ListMultipartUploadParts"], Resource = "${local.bucket}/${local.resultados}/*" }
    ]
  })
}

resource "aws_iam_role" "registro" {
  name = "registro-lf-${var.database}"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Action = "sts:AssumeRole", Principal = { Service = "lakeformation.amazonaws.com" } }]
  })
}

resource "aws_iam_role_policy" "registro" {
  name = "leer-modelos"
  role = aws_iam_role.registro.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = "s3:GetBucketLocation", Resource = local.bucket },
      { Effect = "Allow", Action = "s3:ListBucket", Resource = local.bucket, Condition = { StringLike = { "s3:prefix" = ["modelos", "modelos/*"] } } },
      { Effect = "Allow", Action = "s3:GetObject", Resource = "${local.modelos}/*" }
    ]
  })
}

resource "aws_lakeformation_resource" "modelos" {
  hybrid_access_enabled = false
  arn                   = local.modelos
  role_arn              = aws_iam_role.registro.arn
  depends_on            = [aws_iam_role_policy.registro]
}

# El provider gestiona grants positivos. Al migrar las tablas existentes, quitamos
# únicamente el grant heredado de IAMAllowedPrincipals si la cuenta lo asignó.
resource "terraform_data" "permisos_iniciales" {
  triggers_replace = [var.database, aws_lakeformation_resource.modelos.id, filesha256("${path.module}/permisos_iniciales.py")]
  provisioner "local-exec" {
    interpreter = [fileexists("../.venv/Scripts/python.exe") ? "../.venv/Scripts/python.exe" : "../.venv/bin/python"]
    command     = "${path.module}/permisos_iniciales.py"
    environment = {
      LAB_DATABASE = var.database
      LAB_BUCKET   = var.bucket
      LAB_ACCOUNT  = data.aws_caller_identity.actual.account_id
    }
  }
}

resource "aws_lakeformation_permissions" "base" {
  principal   = aws_iam_role.analista.arn
  permissions = ["DESCRIBE"]
  database { name = var.database }
  depends_on = [terraform_data.permisos_iniciales]
}

resource "aws_lakeformation_permissions" "gold" {
  count       = var.autorizar_gold ? 1 : 0
  principal   = aws_iam_role.analista.arn
  permissions = ["SELECT"]
  lf_tag_policy {
    resource_type = "TABLE"
    expression {
      key    = var.lf_tag_key
      values = ["public"]
    }
  }
  depends_on = [terraform_data.permisos_iniciales]
}

output "rol_arn" { value = aws_iam_role.analista.arn }
output "workgroup" { value = aws_athena_workgroup.analista.name }
