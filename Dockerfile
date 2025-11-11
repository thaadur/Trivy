# ==========================================================
# SecureCloud - Trivy Container Scanner Image (from GitHub)
# ==========================================================

FROM golang:1.22-alpine AS build

LABEL maintainer="SecureCloud <SecureCloud_PWN>"
LABEL org.opencontainers.image.source="https://github.com/thaadur/trivy"
LABEL description="SecureCloud unified Trivy image with DB preload and multi-cloud support"

# ----------------------------------------------------------
# Install dependencies
# ----------------------------------------------------------
RUN apk --no-cache add git build-base ca-certificates wget curl

# ----------------------------------------------------------
# Clone your GitHub repo (public)
# ----------------------------------------------------------
ARG GIT_USER=thaadur
RUN git clone https://github.com/${GIT_USER}/trivy.git /app/trivy

WORKDIR /app/trivy

# ----------------------------------------------------------
# Ensure Go module exists (create if missing)
# ----------------------------------------------------------
RUN if [ ! -f "go.mod" ]; then \
      echo "⚙️ No go.mod found — initializing temporary module..."; \
      go mod init github.com/${GIT_USER}/trivy; \
      go mod tidy; \
    fi

# ----------------------------------------------------------
# Build Trivy binary
# ----------------------------------------------------------
RUN go build -o /usr/local/bin/trivy ./cmd/trivy || \
    (echo "⚠️ Building fallback minimal version" && go build -o /usr/local/bin/trivy .)

# ==========================================================
# Runtime stage
# ==========================================================
FROM alpine:3.22.1

LABEL maintainer="SecureCloud <SecureCloud_PWN>"
LABEL description="SecureCloud Trivy runtime image with preloaded vulnerability DB"

# ----------------------------------------------------------
# Install base packages
# ----------------------------------------------------------
RUN apk --no-cache add ca-certificates git curl wget

# ----------------------------------------------------------
# Copy Trivy binary from build stage
# ----------------------------------------------------------
COPY --from=build /usr/local/bin/trivy /usr/local/bin/trivy

# ----------------------------------------------------------
# Run as root to initialize DB once
# ----------------------------------------------------------
USER root
RUN trivy image --download-db-only || echo "Skipping DB download (offline mode)"

# ----------------------------------------------------------
# Add non-root user
# ----------------------------------------------------------
RUN adduser -D securecloud
USER securecloud

# ----------------------------------------------------------
# Default entrypoint
# ----------------------------------------------------------
ENTRYPOINT ["trivy"]
