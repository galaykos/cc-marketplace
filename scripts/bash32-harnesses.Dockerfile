# The image scripts/bash32-harnesses.sh runs the plugin harnesses in: bash 3.2.57 as /bin/bash, the only bash on it, beside GNU userland, python3, node and git, as a non-root user. Its FROM is the repo's one bash:3.2 pin, which bash32-check.sh reads too.
# Misses: macOS's own userland (BSD tools, APFS); a browser (no Chromium: render cases skip themselves); Node 24 (Alpine 3.22's nodejs-current is 23.11). apk versions float within Alpine 3.22.
# Why, limits, history: rationale/derivations/scripts.md § scripts/bash32-harnesses.sh
FROM bash:3.2@sha256:2556c2da19c32c1614d318645c73a7bf64d38be21cf69e98e3ca51f053983719
RUN apk add --no-cache coreutils findutils grep sed gawk diffutils tar procps util-linux iproute2 \
      python3 jq git nodejs-current curl zip unzip mailcap musl-locales shellcheck \
 && ! apk info -e bash \
 && ln -s /usr/local/bin/bash /bin/bash \
 && [ "$(/bin/bash -c 'echo "${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}"')" = 3.2 ] \
 && adduser -D -u 1001 u \
 && git config --system user.name harness \
 && git config --system user.email harness@example.invalid \
 && git config --system init.defaultBranch master
# What musl already picks with no LANG set, named for a tool that reads LANG itself.
ENV LANG=C.UTF-8
USER u
WORKDIR /home/u
