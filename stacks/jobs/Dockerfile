FROM alpine:3.21

RUN apk add --no-cache rclone restic curl tzdata

ARG SUPERCRONIC_VERSION=v0.2.33
ADD https://github.com/aptible/supercronic/releases/download/${SUPERCRONIC_VERSION}/supercronic-linux-amd64 /usr/local/bin/supercronic
RUN chmod +x /usr/local/bin/supercronic

# supercronic skips a run while the previous one is still going (no overlap).
# absolute path is required: as PID 1 supercronic re-execs argv[0] for zombie
# reaping, and that exec does no PATH lookup
CMD ["/usr/local/bin/supercronic", "/app/crontab"]
