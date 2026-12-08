# tFolderAudit – bản máy chủ (NAS Synology / QNAP / TrueNAS / Unraid, Docker)
#   docker build -t tfolderaudit .
#   docker compose up -d        (xem docker-compose.yml)
# Giao diện web: http://<NAS>:8080/  ·  dữ liệu cần quét gắn vào /data (chỉ đọc)  ·  báo cáo ở /reports  ·  cấu hình ở /config

FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends fpc && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY src ./src
COPY lang ./lang
COPY assets ./assets
COPY tfacli.lpr ./
RUN mkdir -p lib/cli bin && fpc -O2 -dTFA_CONSOLE -Fusrc -FUlib/cli -FEbin tfacli.lpr && strip bin/tfacli

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates tzdata acl attr curl && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /data /reports /config
COPY --from=build /src/bin/tfacli /usr/local/bin/tfolderaudit
ENV TFA_CONFIG=/config TFA_REPORTS=/reports TFA_DATA=/data TFA_PORT=8080 TZ=Asia/Ho_Chi_Minh
VOLUME ["/config", "/reports"]
EXPOSE 8080
HEALTHCHECK --interval=60s --timeout=5s CMD ["/bin/sh", "-c", "exec 3<>/dev/tcp/127.0.0.1/8080 || exit 1"]
ENTRYPOINT ["/usr/local/bin/tfolderaudit"]
CMD ["--serve"]
