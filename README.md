# terraform-counter-app

A two-container visit-counter app (a Python web app plus Redis), built with Terraform and the Docker provider.

I first built this app with Docker Compose in [compose-visit-counter](https://github.com/llNitishAnandll/compose-visit-counter). This project rebuilds the same setup as Terraform code, to show how Compose concepts map to Terraform resources.

## Architecture

```
 your machine ──:8000──► [ web-container ] ──"redis:6379"──► [ redis-container ]
                          Python app                           database
                                                                  │
                         all on the "counter-net" network   counter-redis-data (volume)
```

## What it builds

| Compose | Terraform resource | Purpose |
|---|---|---|
| The default network | `docker_network.app` | Private network for both containers |
| `redis-data` volume | `docker_volume.redis_data` | Keeps Redis data outside the container |
| `image: redis` | `docker_image.redis` | Pulls a pinned Redis image |
| `build: .` | `docker_image.web` with a `build` block | Builds the app image from the `Dockerfile` |
| `redis` service | `docker_container.redis` | Redis with AOF persistence, volume on `/data`, DNS alias `redis` |
| `web` service | `docker_container.web` | The app, with `REDIS_HOST=redis` and port 8000 published |

## Files

| File | Purpose |
|---|---|
| `main.tf` | Provider, network, volume, images and containers |
| `variables.tf` | Image names, container names and ports |
| `outputs.tf` | Values printed after `apply` |
| `app.py`, `requirements.txt`, `Dockerfile` | The web app and how to build its image |
| `.gitignore` | Keeps state files and the provider cache out of Git |

## Run it

```bash
terraform init
terraform plan
terraform apply
curl localhost:8000     # Counter: 1, 2, 3...
terraform output        # show the outputs again
terraform destroy
```

## Outputs

```
app_url              = "http://localhost:8000"
redis_container_name = "redis-container"
web_container_name   = "web-container"
```

Adding outputs changes no real infrastructure. Terraform just saves the values to its state. On AWS, this is how you'd get things like a load balancer URL or a database endpoint after building.

## How it works

**Building the image.** A `docker_image` with only a `name` tells Terraform to pull that image. Adding a `build` block tells it to build instead, the same as `docker build -t counter-web:1.0 .`. The name is just the label for the image it builds, so it doesn't need to exist beforehand. Docker looks for a file called `Dockerfile` in the `context` folder by default.

```hcl
resource "docker_image" "web" {
  name = var.web_image
  build {
    context = "."
  }
}
```

**Container networking.** Both containers join `counter-net`. The `aliases = ["redis"]` setting gives the Redis container the DNS name `redis`, which is what the app uses to find it.

**Order of creation.** I didn't specify an order. Terraform worked it out from the references and ran independent steps in parallel:

```
network, volume, redis image, web image   ← all started at the same time
redis container                           ← after its image, network and volume
web image                                 ← build took about 17s
web container                             ← after its image and Redis (depends_on)
```

## Destroy deletes the data

`terraform destroy` removed the volume along with everything else, so the count went back to 1 after the next `apply`. Docker Compose behaves differently:

| Command | Containers | Volume |
|---|---|---|
| `docker compose down` | Removed | Kept |
| `docker compose down -v` | Removed | Deleted |
| `terraform destroy` | Removed | Deleted, because Terraform manages it |

On real infrastructure the same applies to databases and S3 buckets. Important resources can be protected with:

```hcl
lifecycle {
  prevent_destroy = true
}
```

## Things I debugged

- **The image wasn't being built.** Without the `build` block, Terraform tried to pull `counter-web:1.0` from Docker Hub, where it doesn't exist.
- **`env` syntax.** The Docker provider expects a list of `"NAME=value"` strings (`env = ["REDIS_HOST=redis"]`), not the map style Compose uses.
- **The counter started at 28 on a brand-new volume.** The container logs showed one request every second. A `while true` curl loop from an earlier test was still running in another terminal and started hitting the new app as soon as it came up.

## Git hygiene

`.gitignore` excludes:

```
.terraform/
*.tfstate
*.tfstate.*
```

- `terraform.tfstate` is Terraform's record of what it built. On real cloud resources it can contain secrets, so it never goes in Git.
- `.terraform.lock.hcl` **is** committed, so everyone gets the same provider version.

## What I learned

- Compose services, networks and volumes map directly to Terraform resources.
- `docker_image` pulls by default and builds when it has a `build` block.
- `networks_advanced` with `aliases` is how containers find each other by name.
- Terraform orders work from references and runs independent resources in parallel.
- Outputs expose useful values after `apply`.
- `destroy` deletes data too.
- `terraform fmt` tidies formatting, and `terraform validate` catches errors without creating anything.
