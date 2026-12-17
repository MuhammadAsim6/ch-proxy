FROM golang:1.27.5-bookworm@sha256:d4287285014a0f2664e06158c254c19ac707abbdc2120e66cf6a5b6b6d29ed8f AS build
WORKDIR /src
ENV GOTOOLCHAIN=local
COPY go.mod go.sum ./
RUN go mod download
COPY . .

# Release builds supply the exact tag and full commit SHA as build arguments.
ARG BUILD_TAG=dev
ARG BUILD_REVISION=local
RUN CGO_ENABLED=0 go build -trimpath -mod=readonly \
    -ldflags="-X main.buildTime=$(date -u '+%Y-%m-%d_%H:%M:%S') -X main.buildRevision=${BUILD_REVISION} -X main.buildTag=${BUILD_TAG}" \
    -o /chproxy . && mkdir -m 1777 /empty-tmp

FROM scratch
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
# The proxy buffers some responses in temporary files.
COPY --from=build /empty-tmp /tmp
COPY --from=build /chproxy /chproxy

# Compose mounts the config and TLS key as root-only files.
USER 0:0
EXPOSE 9090 8443
ENTRYPOINT ["/chproxy"]
CMD ["--help"]
