# syntax=docker/dockerfile:1
#
# Imagem do backend do Mug (Vapor). Build em duas etapas.
# IMPORTANTE: o contexto de build é a RAIZ do repositório (precisa de MugKit/ e Backend/).
#   docker build -t mug-backend .

# ============================================================
# Etapa de build
# ============================================================
FROM swift:6.0-jammy AS build

RUN export DEBIAN_FRONTEND=noninteractive DEBCONF_NONINTERACTIVE_SEEN=true \
    && apt-get -q update \
    && apt-get -q dist-upgrade -y \
    && apt-get -q install -y libjemalloc-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

# Pacote compartilhado + backend (o Backend depende de ../MugKit via path).
COPY ./MugKit ./MugKit
COPY ./Backend ./Backend

WORKDIR /build/Backend

# Build release com stdlib estática, para rodar numa imagem Ubuntu enxuta.
RUN swift build -c release --static-swift-stdlib -Xlinker -ljemalloc

# Copia o executável para um diretório de staging.
RUN mkdir -p /staging \
    && cp "$(swift build -c release --show-bin-path)/App" /staging/App

# ============================================================
# Etapa de runtime
# ============================================================
FROM ubuntu:jammy

RUN export DEBIAN_FRONTEND=noninteractive DEBCONF_NONINTERACTIVE_SEEN=true \
    && apt-get -q update \
    && apt-get -q dist-upgrade -y \
    && apt-get -q install -y ca-certificates tzdata libjemalloc2 libcurl4 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=build /staging /app

# Dentro do container, ouvir em todas as interfaces e persistir o banco no volume.
ENV HOST=0.0.0.0
ENV PORT=8080
ENV DATABASE_PATH=/data/db.sqlite
RUN mkdir -p /data

EXPOSE 8080

ENTRYPOINT ["./App"]
CMD ["serve", "--env", "production"]
