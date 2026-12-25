FROM --platform=$BUILDPLATFORM golang:1.27.4-alpine3.23@sha256:f70850ef6ce341e8b6427f677049145d63c0b7ce002d4d7e3d464828b1b96dcd AS build_deps
ARG TARGETOS
ARG TARGETARCH

RUN apk add --no-cache git

WORKDIR /workspace

ENV GOCACHE=/go-cache-${TARGETOS}-${TARGETARCH} GOMODCACHE=/gomod-cache-${TARGETOS}-${TARGETARCH} GOOS=${TARGETOS} GOARCH=${TARGETARCH} CGO_ENABLED=0

COPY go.mod go.sum ./

RUN --mount=type=cache,target=${GOMODCACHE} \
    go mod download -x

FROM --platform=$BUILDPLATFORM build_deps AS build

COPY . .

RUN --mount=type=cache,target=${GOMODCACHE} \
    --mount=type=cache,target=${GOCACHE} \
    go build -v -o webhook -ldflags '-w -extldflags "-static"' .

FROM alpine:3.24.4@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

RUN apk add --no-cache ca-certificates \
    && addgroup --system --gid 1000 appuser \
    && adduser --system --uid 1000 --ingroup appuser appuser

COPY --from=build --chmod=770 --chown=1000:1000 /workspace/webhook /usr/local/bin/webhook

USER 1000

ENTRYPOINT ["webhook"]
