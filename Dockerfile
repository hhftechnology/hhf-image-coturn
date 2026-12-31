FROM coturn/coturn@sha256:974824bdefa8759b7aa4508daf5066fdd9f5411e925055b6132fb2904aecca01
USER root
# Recreate executable from identical bytes, without upstream file capabilities.
RUN set -eux; cat /usr/bin/turnserver >/usr/bin/turnserver.hhf; chmod 0555 /usr/bin/turnserver.hhf; cmp /usr/bin/turnserver /usr/bin/turnserver.hhf; mv /usr/bin/turnserver.hhf /usr/bin/turnserver
COPY --chmod=0555 entrypoint-hhf.sh /usr/local/bin/entrypoint-hhf.sh
COPY LICENSES/ /usr/share/licenses/hhf-upstream/
USER 65534:65533
ENTRYPOINT ["/usr/local/bin/entrypoint-hhf.sh"]
CMD ["serve"]
LABEL org.opencontainers.image.vendor="HHF Technology" org.opencontainers.image.title="HHF independent Coturn packaging candidate"
