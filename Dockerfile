FROM ubuntu:24.04

SHELL ["/bin/bash", "-c"]

ENV DEBIAN_FRONTEND=noninteractive
ENV HOME="/home/docker"
ENV PIP_BREAK_SYSTEM_PACKAGES=1

# ---- Build arguments (override with --build-arg) ----
ARG NODE_VERSION=26
ARG GO_VERSION=1.27.5
ARG RUST_VERSION=stable

# Export to environment
ENV NODE_VERSION=${NODE_VERSION}
ENV GO_VERSION=${GO_VERSION}
ENV RUST_VERSION=${RUST_VERSION}

WORKDIR ${HOME}

# ---- Base dependencies ----
RUN apt-get update -y && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
    sudo \
    curl \
    wget \
    unzip \
    vim \
    gh \
    git \
    jq \
    build-essential \
    libssl-dev \
    libffi-dev \
    ca-certificates \
    gnupg \
    sqlite3 \
    lsb-release \
    python3 \
    python3-pip \
    python3-venv \
    python3-dev && \
    rm -rf /var/lib/apt/lists/*

# ---- Create non-root user ----
RUN useradd -m -s /bin/bash docker && \
    usermod -aG sudo docker && \
    echo "docker ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/docker && \
    chmod 0440 /etc/sudoers.d/docker

# ---- Configure Python ----
RUN ln -sf /usr/bin/python3 /usr/bin/python

# ---- Install Node.js ----
RUN curl -fsSL https://deb.nodesource.com/setup_${NODE_VERSION}.x | bash - && \
    apt-get install -y nodejs && \
    npm install -g corepack && \
    corepack enable && \
    corepack prepare pnpm@latest --activate

# ---- Install Go ----
RUN wget https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz && \
    rm -rf /usr/local/go && \
    tar -C /usr/local -xzf go${GO_VERSION}.linux-amd64.tar.gz && \
    rm go${GO_VERSION}.linux-amd64.tar.gz

ENV PATH="/usr/local/go/bin:${PATH}"

# ---- Install Rust ----
RUN curl https://sh.rustup.rs -sSf | sh -s -- -y --default-toolchain ${RUST_VERSION}

ENV PATH="${HOME}/.cargo/bin:${PATH}"
RUN rustup update

# ---- Copy scripts ----
COPY scripts/* ./
RUN chmod +x *.sh && \
    ./image.sh && \
    chown -R docker:docker ${HOME}

# ---- Switch user ----
USER docker

ENTRYPOINT ["./start.sh"]
