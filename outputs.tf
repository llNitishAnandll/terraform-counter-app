output "app_url" {
    value = "http://localhost:${var.external_port}"
}

output "redis_container_name" {
    value = docker_container.redis.name
}
output "web_container_name" {
    value = docker_container.web.name
}

