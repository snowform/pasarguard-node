FROM golang:1.26.2-alpine AS builder


RUN apk update && apk add --no-cache make curl bash git

WORKDIR /src
ENV GOPROXY=https://goproxy.io,direct
ENV GONOSUMDB=*
ENV GOFLAGS=-mod=mod
ENV GOPRIVATE=*

COPY go.mod go.sum ./
RUN go mod download

COPY . .

RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 make NAME=main build
RUN GOOS=linux GOARCH=amd64 make install_xray

# ─────────────────────────────────────────────
FROM alpine:latest

LABEL org.opencontainers.image.source="https://github.com/PasarGuard/node"
LABEL org.opencontainers.image.description="PasarGuard Node"

RUN apk update && apk add --no-cache \
    wireguard-tools \
    nftables \
    iproute2 \
    procps \
    ca-certificates \
    tzdata \
    openssl \
  && rm -rf /var/cache/apk/*

WORKDIR /app

COPY --from=builder /src/main             /app/main
COPY --from=builder /usr/local/bin/xray   /usr/local/bin/xray
COPY --from=builder /usr/local/share/xray /usr/local/share/xray
COPY entrypoint.sh                        /app/entrypoint.sh

# Bake certs and API key into the image
ARG API_KEY=69c84c4f-7786-4d32-b3f5-88c000189047
COPY certs-prod/ssl_cert.pem /var/lib/pg-node/certs/ssl_cert.pem
COPY certs-prod/ssl_key.pem  /var/lib/pg-node/certs/ssl_key.pem

RUN chmod +x /app/entrypoint.sh /app/main \
  && mkdir -p /var/lib/pg-node/generated

ENV SERVICE_PORT=62050 \
    SERVICE_PROTOCOL=grpc \
    SSL_CERT_FILE=/var/lib/pg-node/certs/ssl_cert.pem \
    SSL_KEY_FILE=/var/lib/pg-node/certs/ssl_key.pem \
    GENERATED_CONFIG_PATH=/var/lib/pg-node/generated \
    XRAY_EXECUTABLE_PATH=/usr/local/bin/xray \
    XRAY_ASSETS_PATH=/usr/local/share/xray \
    NODE_HOST=0.0.0.0

# Bake API key as env
ARG API_KEY=69c84c4f-7786-4d32-b3f5-88c000189047
ENV API_KEY=${API_KEY}

EXPOSE 62050

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD nc -z localhost ${SERVICE_PORT} || exit 1

ENTRYPOINT ["/app/entrypoint.sh"]
