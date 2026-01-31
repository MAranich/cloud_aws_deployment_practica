################################################################################
# OUTPUTS DE CIBERSEGURIDAD
################################################################################

# 1. Acceso al Contenido Público (Criterio: Public Content Security)
output "website_url" {
  description = "URL pública del sitio web estático"
  value       = "http://${aws_s3_bucket_website_configuration.website.website_endpoint}"
}

# 2. Acceso a la Aplicación (Criterio: Secure Load Distribution)
output "alb_dns_name" {
  description = "DNS del Balanceador para acceder a la API de Pokemon"
  value       = "http://${aws_lb.pokemonlb.dns_name}"
}

# 3. Datos de la Base de Datos (Para pruebas de conectividad interna)
output "rds_endpoint" {
  description = "Endpoint de la base de datos (Solo accesible desde la subred privada)"
  value       = aws_db_instance.postgres.endpoint
}

# 4. Verificación de Seguridad: Bucket de Datos
output "data_bucket_name" {
  description = "Nombre del bucket privado (Verificar que NO tiene acceso público)"
  value       = aws_s3_bucket.private_bucket_2.id
}
