# opcs-rust apt repository

Install the `opcs` command from [opcs-rust](https://github.com/opcs-rust/opcs-rust)
on Debian or Ubuntu (amd64 and arm64):

```sh
(
  set -e
  key=$(mktemp)
  trap 'rm -f "$key"' EXIT
  curl -fsSL https://opcs-rust.github.io/apt/opcs-archive-keyring.gpg -o "$key"
  echo "1aca580c99dd89b45fde9fb3adbd85852506b1c8d70f0cb80db3a5a684e9eca3  $key" | sha256sum -c -
  sudo install -m 0644 "$key" /usr/share/keyrings/opcs-archive-keyring.gpg
  echo "deb [signed-by=/usr/share/keyrings/opcs-archive-keyring.gpg] https://opcs-rust.github.io/apt stable main" |
    sudo tee /etc/apt/sources.list.d/opcs.list
  sudo apt update
  sudo apt install opcs
)
```

Then, for example:

```sh
opcs parse H22.9
opcs check Z94.2 M10.4
opcs fake --count 3 --seed 42   # synthetic episodes
```

The repository metadata (`InRelease` and `Release.gpg`) is signed with OpenPGP
key `82BF111F447042D14B08AF68D2724C1A0E3153FD`.

## Release

1. Set `version` and `sha256` in `build.sh`.
2. `./build.sh && ./test.sh` (uses rootless Podman when running, or Docker;
   if containers cannot resolve host names, prefix each script with
   `CONTAINER_FLAGS="--dns 1.1.1.1"` or `DOCKER_FLAGS="--dns 1.1.1.1"`).
3. `./repository.sh 82BF111F447042D14B08AF68D2724C1A0E3153FD`, then commit
   and push `docs/`.

opcs-rust is independent work, not affiliated with or endorsed by NHS
England, and ships no OPCS-4 classification content.
