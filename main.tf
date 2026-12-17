terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "app" {
  name = "counter-net" # any name, e.g. "counter-net"
}

resource "docker_volume" "redis_data" {
  name = "counter-redis-data"

  lifecycle {
    prevent_destroy = true
  }
}

resource "docker_image" "redis" {
  name = var.redis_image # which variable?
}

resource "docker_container" "redis" {
  name    = var.redis_container_name    # which variable?
  image   = docker_image.redis.image_id # reference the redis image block
  command = ["redis-server", "--appendonly", "yes"]
  restart = "unless-stopped"

  networks_advanced {
    name    = docker_network.app.name # reference the network block's name
    aliases = ["redis"]               # the DNS name your app looks for
  }

  volumes {
    volume_name    = docker_volume.redis_data.name # reference the volume block's name
    container_path = "/data" 
  }
}

resource "docker_image" "web" {
  name = var.web_image

  build {
    context = "."
  } # which variable?
}

resource "docker_container" "web" {
  name    = var.web_container_name    # which variable?
  image   = docker_image.web.image_id # reference the web image block
  restart = "unless-stopped"

  env = ["REDIS_HOST=redis"]

  networks_advanced {
    name    = docker_network.app.name # reference the network block's name
    aliases = ["web"]                 # the DNS name your app looks for
  }

  ports {
    internal = var.internal_port # which variable?
    external = var.external_port # which variable?
  }

  depends_on = [docker_container.redis]
}