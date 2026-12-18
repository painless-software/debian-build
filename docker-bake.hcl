# A stack's images, built together to share layers:
#
#   STACK=django DEBIAN=trixie-slim docker buildx bake --load

variable "REGISTRY" {
  default = "ghcr.io/painless-software"
}

variable "STACK" {
  default = "django"
}

variable "DEBIAN" {
  default = "trixie-slim"
}

group "default" {
  targets = ["stack", "hooks", "browser"]
}

target "image" {
  context = "."
  args = {
    DEBIAN_TAG = DEBIAN
    STACK = STACK
  }
  labels = {
    "org.opencontainers.image.source" = "https://github.com/painless-software/debian-build"
  }
}

target "stack" {
  inherits = ["image"]
  target = STACK
  tags = ["${REGISTRY}/debian-build-${STACK}:${DEBIAN}"]
}

target "hooks" {
  inherits = ["image"]
  target = "hooks"
  tags = ["${REGISTRY}/debian-build-${STACK}:${DEBIAN}-hooks"]
}

target "browser" {
  inherits = ["image"]
  target = "browser"
  tags = ["${REGISTRY}/debian-build-${STACK}:${DEBIAN}-browser"]
}
