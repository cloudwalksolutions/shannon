FROM --platform=$BUILDPLATFORM golang:1.27.3 AS build
ARG TARGETOS TARGETARCH
WORKDIR /src
COPY go.mod ./
COPY *.go ./
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags="-s -w" -o /github-proxy .

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /github-proxy /github-proxy
ENTRYPOINT ["/github-proxy"]
