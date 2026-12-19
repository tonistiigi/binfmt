# syntax=docker/dockerfile:1

ARG GO_VERSION=1.27
ARG ALPINE_VERSION=3.25
ARG GOLANGCI_LINT_VERSION=v2.16.0
ARG GOPLS_ANALYZERS_VERSION=v0.3.0

FROM golang:${GO_VERSION}-alpine${ALPINE_VERSION} AS base
RUN apk add --no-cache gcc git musl-dev
WORKDIR /go/src/github.com/tonistiigi/binfmt

FROM base AS lint-base
ARG GOLANGCI_LINT_VERSION
RUN wget -O- -nv https://raw.githubusercontent.com/golangci/golangci-lint/${GOLANGCI_LINT_VERSION}/install.sh | sh -s -- -b /usr/bin ${GOLANGCI_LINT_VERSION}

FROM lint-base AS validate-golangci
RUN --mount=target=. golangci-lint config verify

FROM base AS gopls-analyzers
ARG GOPLS_ANALYZERS_VERSION
RUN --mount=target=/go/pkg/mod,type=cache --mount=target=/root/.cache,type=cache \
  go install github.com/crazy-max/gopls-analyzers/cmd/gopls-analyzers@${GOPLS_ANALYZERS_VERSION}

FROM gopls-analyzers AS gopls-analyze
RUN --mount=target=. --mount=target=/root/.cache,type=cache \
  gopls-analyzers -list-analyzers && \
  go vet -vettool=/go/bin/gopls-analyzers -exclude-generated ./...

FROM gopls-analyzers AS gopls-fix-run
RUN --mount=target=.,rw --mount=target=/root/.cache,type=cache <<EOF
  set -e
  git add -A -- '*.go'
  gopls-analyzers -fix -exclude-generated ./...
  mkdir /out
  git diff --name-only -z -- '*.go' | while IFS= read -r -d '' file; do
    mkdir -p "/out/$(dirname "$file")"
    cp "$file" "/out/$file"
  done
EOF

FROM scratch AS gopls-fix
COPY --from=gopls-fix-run /out /

FROM lint-base AS lint
RUN --mount=target=. --mount=target=/root/.cache,type=cache \
  golangci-lint run
