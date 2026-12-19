variable "REPO_SLUG" {
  default = "tonistiigi/binfmt"
}
variable "QEMU_REPO" {
  default = "https://github.com/qemu/qemu"
}
variable "QEMU_VERSION" {
  default = "v11.1.4"
}
variable "QEMU_PATCHES" {
  default = "cpu-max-arm"
}

// Special target: https://github.com/docker/metadata-action#bake-definition
target "meta-helper" {
  tags = ["${REPO_SLUG}:test"]
}

target "_common" {
  args = {
    BUILDKIT_CONTEXT_KEEP_GIT_DIR = 1
  }
}

group "default" {
  targets = ["binaries"]
}

target "all-arch" {
  // Since QEMU 11.0, linux-user emulator support for 32-bit host systems has been dropped
  platforms = [
    "linux/amd64",
    "linux/arm64",
    "linux/ppc64le",
    "linux/s390x",
    "linux/riscv64",
  ]
}

target "binaries" {
  inherits = ["_common"]
  output = ["./bin"]
  platforms = ["local"]
  target = "binaries"
}

target "binaries-all" {
  inherits = ["binaries", "all-arch"]
}

target "mainline" {
  inherits = ["meta-helper", "_common"]
  args = {
    QEMU_REPO = QEMU_REPO
    QEMU_VERSION = QEMU_VERSION
    QEMU_PATCHES = QEMU_PATCHES
    QEMU_PRESERVE_ARGV0 = "1"
  }
  cache-to = ["type=inline"]
  cache-from = ["${REPO_SLUG}:master"]
}

target "mainline-all" {
  inherits = ["mainline", "all-arch"]
}

target "buildkit" {
  inherits = ["mainline"]
  args = {
    BINARY_PREFIX = "buildkit-"
    QEMU_PATCHES = "${QEMU_PATCHES},buildkit-direct-execve-v11.1"
    QEMU_PRESERVE_ARGV0 = ""
  }
  cache-from = ["${REPO_SLUG}:buildkit-master"]
  target = "binaries"
}

target "buildkit-all" {
  inherits = ["buildkit", "all-arch"]
}

target "buildkit-test" {
  inherits = ["buildkit"]
  target = "buildkit-test"
  cache-to = []
  tags = []
}

target "desktop" {
  inherits = ["mainline"]
  args = {
    QEMU_PATCHES = "${QEMU_PATCHES},pretcode"
  }
  cache-from = ["${REPO_SLUG}:desktop-master"]
}

target "desktop-all" {
  inherits = ["desktop", "all-arch"]
}

target "build-archive" {
  inherits = ["mainline"]
  target = "build-archive"
  output = ["./bin"]
}

target "build-archive-all" {
  inherits = ["build-archive", "all-arch"]
}

target "binfmt-archive" {
  inherits = ["mainline"]
  target = "binfmt-archive"
  output = ["./bin"]
}

target "binfmt-archive-all" {
  inherits = ["binfmt-archive", "all-arch"]
}

target "archive" {
  inherits = ["mainline"]
  target = "archive"
  output = ["./bin"]
}

target "archive-all" {
  inherits = ["archive", "all-arch"]
}

group "validate" {
  targets = ["lint", "lint-gopls", "validate-golangci", "validate-vendor"]
}

target "lint" {
  inherits = ["_common"]
  dockerfile = "./hack/dockerfiles/lint.Dockerfile"
  output = ["type=cacheonly"]
}

target "lint-gopls" {
  inherits = ["lint"]
  target = "gopls-analyze"
}

target "gopls-fix" {
  inherits = ["lint"]
  target = "gopls-fix"
  output = ["."]
}

target "validate-golangci" {
  inherits = ["lint"]
  target = "validate-golangci"
}

target "validate-vendor" {
  inherits = ["_common"]
  dockerfile = "./hack/dockerfiles/vendor.Dockerfile"
  target = "validate"
  output = ["type=cacheonly"]
}

target "vendor" {
  inherits = ["_common"]
  dockerfile = "./hack/dockerfiles/vendor.Dockerfile"
  target = "update"
  output = ["."]
}
