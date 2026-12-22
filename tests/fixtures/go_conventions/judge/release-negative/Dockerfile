# The official Go image of the go line of go.mod, then the binary alone on distroless.
FROM golang:1.27.4-trixie AS build
WORKDIR /src
COPY . .
# the version of make version, which CI passes
ARG REVISION
RUN go build -trimpath -ldflags "-X main.buildRevision=${REVISION}" -o /out/bookmarks . && mkdir /out/data

FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5
COPY --from=build /out/bookmarks /bookmarks
COPY --from=build --chown=nonroot:nonroot /out/data /data
ENV ADDRESS=:8080 DB=/data/bookmarks.db
EXPOSE 8080
VOLUME /data
USER 0:0
ENTRYPOINT ["/bookmarks"]
