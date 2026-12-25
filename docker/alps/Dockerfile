# There are no images and no releases of Alps
FROM golang:1.26-alpine AS build
ADD https://github.com/migadu/alps.git#8142fd1daca7d4f98b01f3c758276cf07d50ae79 /src
WORKDIR /src
COPY open-mailbox.js frontend/dist/
COPY --from=webmail server.go cmd/alps/
RUN sed -i 's#<head>#<head><script src="/open-mailbox.js"></script><script src="/webmail/mailboxes.js" defer></script>#' \
      frontend/dist/index.html && \
    sed -i 's/^\t\tHandler:      s,$/\t\tHandler:      withMenu(s),/' cmd/alps/main.go && grep -q 'withMenu(s)' cmd/alps/main.go && \
    CGO_ENABLED=0 go build -ldflags="-s -w" -o /alps ./cmd/alps

FROM scratch
COPY --from=build /alps /alps
COPY alps.toml /alps.toml
ENV SSL_CERT_FILE=/certs/ca.pem
ENTRYPOINT ["/alps", "-config", "/alps.toml"]
