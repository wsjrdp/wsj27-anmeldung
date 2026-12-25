FROM golang:1.26-alpine AS build
WORKDIR /src
COPY main.go ./
RUN go mod init mailpit-with-menu && CGO_ENABLED=0 go build -ldflags="-s -w" -o /mailpit-with-menu .

FROM ghcr.io/axllent/mailpit:v1.35.1
COPY --from=build /mailpit-with-menu /
ENTRYPOINT ["/mailpit-with-menu"]
