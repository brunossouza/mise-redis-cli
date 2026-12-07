# mise-redis-cli

[Português (Brasil)](README.pt-BR.md)

A [mise](https://mise.jdx.dev/) tool plugin for the official standalone
[`redis-cli`](https://redis.io/docs/latest/operate/oss_and_stack/install/install-stack/install-redis-cli/).
It installs the client only, not the Redis server.

## Requirements

- Linux or macOS on amd64/x86_64 or arm64/aarch64.
- A recent mise with Lua tool plugin support.
- `curl`, `xargs`, and a POSIX shell for version discovery.
- Network access to GitHub and `packages.redis.io`.

Windows is not supported natively; use WSL with a supported Linux architecture.

## Install and use

```sh
mise plugins install redis-cli https://github.com/brunossouza/mise-redis-cli
mise ls-remote redis-cli
mise use --global redis-cli@latest
redis-cli --version
```

For a project or a one-off command:

```sh
mise use redis-cli@8.8.0
mise exec redis-cli@8.10.0 -- redis-cli --version
```

Each version is installed in mise's own directory, without sudo. mise manages
activation, switching and removal (`mise uninstall redis-cli@8.8.0`).

## Versions and verification

The plugin discovers Redis tags through the paginated GitHub API and checks
whether each corresponding standalone binary exists for the current OS and
architecture. It also checks the Redis `stable` pointer. Only confirmed
artifacts for that platform are listed, so results can vary between machines.
GitHub API rate limits and network errors can prevent version discovery; mise
can use its configured GitHub token. The check makes concurrent HTTP requests
and may take longer on slow networks.

Redis does not publish a complete standalone-binary index. A Redis tag does not
guarantee that a binary was published, and binaries without matching Redis tags
or the stable pointer may not be discovered. The package host returns HTTP 403
for some missing artifacts; the plugin treats 403 and 404 for individual
candidates as unavailable and fails if the stable artifact is inaccessible.
mise also attempts a full, explicitly requested version even when it is absent
from the list; installation succeeds only if its binary and checksum exist.

The plugin considers Redis release-candidate tags as well as stable tags. mise
normally excludes prereleases from version resolution; use
`mise ls-remote --prerelease redis-cli` or mise's `prereleases` setting to
include them. Enabling prereleases can also change what `latest` resolves to.

Downloads use the official versioned binaries and their SHA-256 files; a missing
or invalid checksum stops installation. Checksums from the same server detect
corruption but do not protect against a compromised source.

## Potential improvements

- Consider building historical versions from Redis source when standalone
  binaries are unavailable, subject to source availability and compatibility.
  This would require additional build dependencies and time.
- Reduce version discovery time and network requests, for example through caching
  or a complete upstream binary index if one becomes available.
- Improve detection of missing artifacts versus access errors when the package
  host responds with HTTP 403.
- Verify signatures or attestations if Redis publishes them for these binaries.
- Expand tests across supported architectures and network failure scenarios.

## Development

```sh
mise run test  # mocked hook tests plus two real installs in an isolated mise directory
mise run lint
mise run ci
```

The integration test requires network access. CI runs on Linux and macOS.

## License

MIT. The Redis binaries have their own licensing terms; see the
[upstream project](https://github.com/redis/redis-cli-static).
