# Review-only provenance

Independent HHF Technology container packaging candidate. Not yet approved for redistribution or production use.

- Official Coturn release 4.19.2: https://github.com/coturn/coturn/releases/tag/4.19.2; exact source revision 32d62f3be6180bd9e870e5d5bb4c047075b4627c (release commit unsigned).
- Official Docker packaging 4.19.2-r0: https://github.com/coturn/coturn/releases/tag/docker/4.19.2-r0; exact packaging revision 04fad0c85e0c03acc16dbd56ee0134c6a57b45a3 (GitHub reports valid signed commit).
- Official OCI index coturn/coturn@sha256:974824bdefa8759b7aa4508daf5066fdd9f5411e925055b6132fb2904aecca01, image labels identify packaging revision.
- Native manifests: AMD64 sha256:6506363a1448d6aba51fbda1f7cf9cd8c727c66a3aed5dcd518249ec6e7d9f68; ARM64 sha256:b8ef8b58b4ccf77e7c84f37a2a4f3da50e9e45087a84aa2b311ffd0cb7d7224f.
- Coturn LICENSE retained from official image and byte-matched against source revision: SHA256 9add1798fa67dba2172d7b160dae18e190470a0ff7f4938fe5aad4122c19dc1f.
- Exact official image libuv LICENSE: SHA256 16de0c32b265cb7d46a6d3bd614f259dd4d693a5e26b3407b04aae8d73041f0c. All inherited license files remain.
- OCI artifact-derived, not source rebuild or reproducibility/signature-equivalence claim. Preserve inherited package notices and verify complete Alpine/musl/OpenSSL/libevent/libuv/other package obligations, source availability, and recipe licensing before redistribution.
- The upstream turnserver binary fails execution with all capabilities dropped. Recreate it from identical bytes (cmp required at build) without inherited file capability; tested under rootless 65534:65533, cap-drop ALL, no-new-privileges, read-only root. The independent entrypoint removes default external-IP auto-detection and refuses missing/empty explicit config and anonymous no-auth option; explicitly enables long-term credentials and disables administrative CLI.
- Fixture uses only an isolated internal Docker bridge with no ports published, no external STUN, synthetic credentials, no TLS/DTLS or internet routing. Real UDP binding, authenticated peer relay five messages returned, incorrect credentials denied; full native ARM64, fresh exact scanning/SBOM, complete redistribution/license review, public NAT/TLS/DTLS/IPv6/TCP relay, performance, and publication remain HOLD.
- Do not reuse the synthetic fixture as a real deployment. A real deployment requires reviewed authentication, network/relay port policy, external IP handling, denied-peer policy, certificate configuration and firewall; never enable unauthenticated external relay.
