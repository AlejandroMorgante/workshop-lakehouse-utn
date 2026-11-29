output "bucket" {
  value = module.landing.bucket
}

output "region" {
  value = module.landing.region
}

output "particiones" {
  value = module.landing.particiones
}

output "database" {
  value = one(module.athena[*].database)
}

output "workgroup" {
  value = one(module.athena[*].workgroup)
}

output "bucket_consultas" {
  value = one(module.athena[*].bucket_consultas)
}
