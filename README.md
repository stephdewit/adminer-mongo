# adminer-mongo

The official [Adminer](https://hub.docker.com/_/adminer) Docker image with its
MongoDB driver enabled: the `mongodb` PHP extension is installed and the driver
is loaded, so "MongoDB alpha" shows in the login form's System list.

## Run

```bash
docker run --rm -p 8080:8080 stephdewit/adminer-mongo
```

Open http://localhost:8080, pick **MongoDB alpha** as the System, and enter the
server (`host[:port]`), username and password. Adminer refuses to log in
without a password, so the MongoDB server needs authentication.

Everything the official image supports still works: `ADMINER_DEFAULT_SERVER`,
`ADMINER_DESIGN`, `ADMINER_PLUGINS`. The MongoDB driver also reads:

- `MONGO_AUTH_SOURCE`: the database to authenticate against (by default the
  one given in the login form, otherwise `admin`).

With Docker Compose:

```yaml
services:
  adminer:
    image: stephdewit/adminer-mongo
    ports:
      - 8080:8080
    environment:
      ADMINER_DEFAULT_SERVER: mongo
  mongo:
    image: mongo
    environment:
      MONGO_INITDB_ROOT_USERNAME: root
      MONGO_INITDB_ROOT_PASSWORD: example
```

## Build and test

```bash
make build test
```

`scripts/smoke-test.sh IMAGE` starts the image next to a throwaway MongoDB and
logs in through the web form. Set `DOCKER=podman` to run it with Podman.

## Releases

CI (`.github/workflows/ci.yaml`) builds and smoke tests the image on every push.
On `main`, when `Dockerfile` or `driver-mongo.php` changed since the last tag,
it also publishes `stephdewit/adminer-mongo` to Docker Hub and pushes the
matching git tag. Renovate's updates release that way too.

The version is Adminer's (the `FROM adminer:X.Y.Z` line of the Dockerfile): a
new Adminer is released as `vX.Y.Z`, any other change to the image as
`vX.Y.Z-1`, `vX.Y.Z-2`… The image is tagged with that version, with `X.Y.Z`
(the latest build of that Adminer) and with `latest`.

Publishing needs a `DOCKERHUB_USERNAME` variable and a `DOCKERHUB_TOKEN`
secret (a Docker Hub access token with write access) on the repository, and a
`RELEASE_SSH_KEY` secret to sign the tag. `make build push` remains as a manual
fallback.
