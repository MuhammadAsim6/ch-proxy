# Built on the server from the unpacked release tarball (see scripts/zig-install-release.sh).
# The context holds only: chproxy, ca-certificates.crt, LICENSE, this file.
FROM scratch
COPY ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY chproxy /chproxy
# The proxy buffers some responses in temporary files. Creates /tmp (root only).
WORKDIR /tmp
# Compose mounts the config and TLS key as root-only files, so run as root.
USER 0:0
EXPOSE 9090 8443
ENTRYPOINT ["/chproxy"]
CMD ["--help"]
