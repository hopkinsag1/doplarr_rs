# Fork build: plain Docker image for linux/amd64 (upstream builds with nix).
# The binary reads its config from ./config.toml, so WORKDIR / means a file
# mounted at /config.toml is found without arguments.

FROM rust:1.96-bookworm AS builder
# Skip the extra components and musl targets listed in rust-toolchain.toml.
ENV RUSTUP_TOOLCHAIN=1.96
# aws-lc-sys (pulled in by rustls) may need cmake.
RUN apt-get update \
    && apt-get install -y --no-install-recommends cmake \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY . .
# No .git in the build context, so pass the commit for build.rs.
ARG GIT_HASH=unknown
ENV GIT_HASH=${GIT_HASH}
RUN cargo build --release --locked -p doplarr

FROM debian:bookworm-slim
# TLS uses rustls with the platform verifier, which reads the system CA store.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
COPY --from=builder /src/target/release/doplarr /usr/local/bin/doplarr
WORKDIR /
# Runs as root, like the upstream nix image, so a read-only mounted config
# is readable whatever its file mode.
ENTRYPOINT ["/usr/local/bin/doplarr"]
