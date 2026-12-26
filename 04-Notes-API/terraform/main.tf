
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.7"
    }
  }
}

provider "docker" {
  host = "unix:///var/run/docker.sock"
}

# Build Docker image from our Notes API
resource "docker_image" "notes_api" {
  name = "notes-api:latest"

  build {
    context = "${path.module}/.."
  }

  triggers = {
    app_file          = filesha1("${path.module}/../app.py")
    dockerfile        = filesha1("${path.module}/../Dockerfile")
    requirements_file = filesha1("${path.module}/../requirements.txt")
  }
}

# Create and run the Notes API container
resource "docker_container" "notes_api" {
  name  = "notes-api-container"
  image = docker_image.notes_api.image_id

  ports {
    internal = 5000
    external = 5000
  }
}
