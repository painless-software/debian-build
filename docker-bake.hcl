# A stack's images, built together to share layers:
#
#   STACK=django DEBIAN=trixie-slim docker buildx bake --load
#   STACK=node24 DEBIAN=trixie-slim docker buildx bake --load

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

# A node stack, e.g. node24, builds the Dockerfile's node stage with Node.js 24
function "stage" {
  params = []
  result = regex_replace(STACK, "[0-9]+$", "")
}

target "image" {
  context = "."
  args = {
    DEBIAN_TAG = DEBIAN
    NODE = stage() == "node" ? trimprefix(STACK, "node") : null
    STACK = stage()
  }
  labels = {
    "org.opencontainers.image.source" = "https://github.com/painless-software/debian-build"
  }
}

target "stack" {
  inherits = ["image"]
  target = stage()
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
