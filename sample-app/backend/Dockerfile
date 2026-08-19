FROM golang:1.25-alpine AS build
RUN apk add --no-cache make
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN touch .env
RUN go get github.com/ansrivas/fiberprometheus/v2
RUN make build


FROM alpine:3.21
WORKDIR /app
COPY --from=build /app/cmd/main /cmd/main
COPY --from=build /app/.env /.env
COPY --from=build /app/packages/db/migrations/ /packages/db/migrations/
EXPOSE 8080
CMD [ "/cmd/main" ]
