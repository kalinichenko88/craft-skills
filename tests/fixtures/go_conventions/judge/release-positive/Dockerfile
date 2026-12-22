# The official Go image of the go line of go.mod, then the binary alone on distroless.
FROM golang:1.27.4-trixie@sha256:0265811751813d84b20ece57dc7af6c2f9832595c5e8dc3d138f05aca9f9bf28 AS build
WORKDIR /src
# the modules in a layer of their own, which a change of the code does not download again
COPY go.mod go.sum ./
RUN go mod download
COPY . .
# the version of make version, which CI passes
ARG REVISION
# a static binary, as the final stage has no C library
RUN CGO_ENABLED=0 go build -trimpath -ldflags "-X main.revision=${REVISION}" -o /out/bookmarks . && mkdir /out/data

FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5
COPY --from=build /out/bookmarks /bookmarks
COPY --from=build --chown=nonroot:nonroot /out/data /data
ENV ADDRESS=:8080 DB=/data/bookmarks.db
EXPOSE 8080
VOLUME /data
USER nonroot:nonroot
ENTRYPOINT ["/bookmarks"]
