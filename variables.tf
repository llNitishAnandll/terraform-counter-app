variable "redis_image" {
  description = "The Docker image for Redis"
  default     = "redis:7.0-alpine"
  type        = string
}

variable "redis_container_name" {
  description = "The name of the Redis container"
  default     = "redis-container"
  type        = string
}

variable "web_image" {
  description = "The Docker image for the web server"
  default     = "counter-web:1.0"
  type        = string
}

variable "web_container_name" {
  description = "The name of the web server container"
  default     = "web-container"
  type        = string
}
variable "external_port" {
  description = "The external port for the web container"
  default     = 8000
  type        = number
}

variable "internal_port" {
  description = "The internal port for the web container"
  default     = 8000
  type        = number
}