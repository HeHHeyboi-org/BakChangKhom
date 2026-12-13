# build: docker build -t bck-backend .   (รันในโฟลเดอร์ backend/)
# run:   docker run -p 8081:8081 -e MONGODB_URI=... -e ADMIN_KEY=... -e ALLOW_ORIGINS=... bck-backend
FROM golang:1.27-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/server .

# distroless/static มี CA certificates ให้แล้ว (ต่อ MongoDB Atlas ผ่าน TLS ได้)
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/server /server
ENV PORT=8081
EXPOSE 8081
USER nonroot:nonroot
ENTRYPOINT ["/server"]
