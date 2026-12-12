# tang

Container image for the [Tang](https://github.com/latchset/tang) server, built with Nix from the `tang` package of the current stable nixpkgs branch.

```
ghcr.io/jhofer-cloud/tang:<major>.<minor>.<build>
```

`<major>.<minor>` is the Tang version (`15` → `15.0`). `<build>` increases whenever the image's Tang closure changes, for example after a nixpkgs bump with a security fix in a dependency. A nixpkgs bump that leaves the closure unchanged publishes nothing. The closure is recorded in the `dev.jhofer.tang.closure` label.

## Running

The image runs `tangd -l -p 8080 /keys` as UID/GID 65534. Mount the key directory read-only at `/keys`. Generate keys once with `tangd-keygen <dir>` (from `nix build .#ci-tools`, under `libexec/`) and keep them in a secret store: they are the only state.

## Development

```
nix build .#default        # image archive, load with `docker load < result`
nix build .#ci-tools       # tangd-keygen, clevis, curl, skopeo, jq
./test/smoke.sh <image>    # clevis round trip against the running image
```
