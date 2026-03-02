# Build from repo root:
#   docker build --target substrate-ingest -t subsquid/substrate-ingest:local .
#   docker build --target chain-status-service -t subsquid/chain-status-service:local .
#   docker build --target substrate-explorer -t subsquid/substrate-explorer:local .

ARG NODE_IMAGE=node:24-bookworm-slim

FROM ${NODE_IMAGE} AS base
RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential python3 \
    && rm -rf /var/lib/apt/lists/*

FROM base AS builder
WORKDIR /squid
COPY . .
RUN node common/scripts/install-run-rush.js install
RUN node common/scripts/install-run-rush.js build

FROM builder AS substrate-ingest-builder
RUN node common/scripts/install-run-rush.js deploy --project @subsquid/substrate-ingest

FROM ${NODE_IMAGE} AS substrate-ingest
ENV NODE_ENV=production
WORKDIR /squid
COPY --from=substrate-ingest-builder /squid/common/deploy /squid
WORKDIR /squid/substrate/substrate-ingest
USER node
EXPOSE 9090
ENTRYPOINT ["node", "./bin/run.js", "--prom-port", "9090"]

FROM builder AS chain-status-service-builder
RUN node common/scripts/install-run-rush.js deploy --project chain-status-service

FROM ${NODE_IMAGE} AS chain-status-service
ENV NODE_ENV=production
WORKDIR /squid
COPY --from=chain-status-service-builder /squid/common/deploy /squid
WORKDIR /squid/util/chain-status-service
USER node
EXPOSE 3000
ENTRYPOINT ["node", "./lib/main.js"]
CMD ["./config.json"]

FROM builder AS substrate-explorer-builder
RUN node common/scripts/install-run-rush.js deploy --project @subsquid/substrate-explorer

FROM ${NODE_IMAGE} AS substrate-explorer
ENV NODE_ENV=production
WORKDIR /squid
COPY --from=substrate-explorer-builder /squid/common/deploy /squid
WORKDIR /squid/substrate/substrate-explorer
USER node
EXPOSE 3000
ENTRYPOINT ["node", "./lib/main.js"]
