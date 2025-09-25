FROM golang:1.25 AS builder
WORKDIR /app

# Copy semua file go
COPY go.mod go.sum ./
RUN go mod download

COPY . .

# Build hanya entrypoint utama (main.go)
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o backend ./main.go

# Stage kedua: image kecil untuk runtime
FROM debian:bullseye-slim
WORKDIR /app
COPY --from=builder /app/backend .
EXPOSE 9000
CMD ["./backend"]
