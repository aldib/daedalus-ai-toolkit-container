# Container images

Dockerfiles for the images of this repository, built through [Taskfile.yml](Taskfile.yml). All images start from the latest Alpine release through the [base image](#base) and run as the non-root user `10001`. They take the base image registry from `BASE_REGISTRY` and the language registries from the `*_REGISTRY_URI` variables.

```text
alpine
└── base
    ├── ci/base
    │   ├── ci/container
    │   └── ci/docs
    └── runtime/base
        └── runtime/nodejs
```

## Images

### base

[Dockerfile.base](src/Dockerfile.base) is the root of every other image. Image: `<namespace>/base`.

| Tool | Source |
|------|--------|
| CA certificates, plus the certificates in `trusted_certificates/` | Alpine `ca-certificates` |
| `tzdata` | Alpine package |
| `tini` (entry point) | Alpine package |
| User `app` (UID `10001`) | `adduser` |

### ci/base

[Dockerfile.ci.base](src/Dockerfile.ci.base) is the base of every CI tool image. Image: `<namespace>/ci/base`.

| Tool | Source |
|------|--------|
| `bash`, `git` | Alpine packages |
| `/workspace` folder (owned by `10001`, trusted by `git`, working directory) | Dockerfile |

### ci/container

[Dockerfile.ci.container](src/Dockerfile.ci.container) is a tool image with the tools that CI jobs use to lint, build, scan and sign container images. Image: `<namespace>/ci/container`.

| Tool | Source |
|------|--------|
| `go-task`, `crane`, `cosign`, `docker-cli`, `docker-cli-buildx` | Alpine packages |
| `chisel`, `trivy`, `gitleaks`, `hadolint` | GitHub release binaries, verified by checksum |

Trivy's configuration is in `config/build/trivy/`, and its vulnerability database is downloaded at build time (`TRIVY_DB_REPOSITORY`; the Java database is not included), so scans need no download. Rebuild the image to refresh it.

The release versions are build arguments (`CHISEL_VERSION`, `TRIVY_VERSION`, `GITLEAKS_VERSION`, `HADOLINT_VERSION`). The install function is in [scripts/build/utils_sh_shell.sh](src/scripts/build/utils_sh_shell.sh).

### ci/docs

[Dockerfile.ci.docs](src/Dockerfile.ci.docs) is a tool image that renders Mermaid and [FINOS CALM](https://calm.finos.org/) diagrams as images. Image: `<namespace>/ci/docs`.

| Tool | Source |
|------|--------|
| `nodejs`, `npm`, `chromium`, `fontconfig`, Noto fonts (`font-noto`, `font-noto-cjk`, `font-noto-emoji`) | Alpine packages |
| `mmdc` (`@mermaid-js/mermaid-cli`) | npm, version `MERMAID_CLI_VERSION` |
| `calm` (`@finos/calm-cli`) | npm, version `CALM_CLI_VERSION` |

A Puppeteer configuration for Chromium is at `/usr/local/share/mermaid/puppeteer-config.json`. Use it with `mmdc -p`.

### runtime/base

[Dockerfile.runtime.base](src/Dockerfile.runtime.base) is the base of every runtime image. It adds no tools to the base image. Image: `<namespace>/runtime/base`.

### runtime/nodejs

[Dockerfile.runtime.nodejs](src/Dockerfile.runtime.nodejs) is the base of Node.js runtime images. Image: `<namespace>/runtime/nodejs`.

| Tool | Source |
|------|--------|
| `nodejs`, pinned to its major and minor version (`NODEJS_VERSION`) | Alpine package |

It sets `NODE_ENV=production`.

## Tasks

Run the tasks from the repository root with `task <task>`. By default the shared taskfile repository must be checked out as a sibling directory named `taskfile`; set `TASKFILE_SHARED_REPO_URL` to its `src` directory to use another location. Each image task validates the Dockerfile with `hadolint`, builds the image and scans it with `trivy`, in that order, after the tasks of the images it is built from.

| Task | Image | Runs first |
|------|-------|------------|
| `image:base` | base | None |
| `image:ci:base` | ci/base | `image:base` |
| `image:ci:container` | ci/container | `image:ci:base` |
| `image:ci:docs` | ci/docs | `image:ci:container` |
| `image:runtime:base` | runtime/base | `image:base` |
| `image:runtime:nodejs` | runtime/nodejs | `image:runtime:base` |
| `image:all` | Every image above | All of them |

The tasks of the shared `src/Taskfile.container.yml` in the taskfile repository are included once per image, under the namespaces `base`, `ci:base`, `ci:container`, `ci:docs`, `runtime:base` and `runtime:nodejs`. Each namespace has these tasks, preset with the image's name, Dockerfile and build context:

| Task | Purpose |
|------|---------|
| `<namespace>:validate` | Lint the Dockerfile with `hadolint` and run `docker build --check`. |
| `<namespace>:build` | Build the image when its sources changed. |
| `<namespace>:scan` | Scan the image for vulnerabilities and secrets with `trivy`. |
| `<namespace>:run` | Run a container from the image. |
| `<namespace>:info`, `<namespace>:login`, `<namespace>:reduce` | Print the configuration, log in to the registry, reduce packages into a root filesystem. |

The namespaces are marked `internal` in [Taskfile.yml](Taskfile.yml), so use the `image:*` tasks or remove `internal` to call them. `base`, `ci:base` and `ci:container` run their tools on the host; the other images run them in the `ci/container` image (`USE_CI_CONTAINER_IMAGE=false` turns that off). The `image:cleanup` and `image:prune` tasks wrap `clean` and `prune`.

Run `task --list-all` to list the tasks.

## Build context

[.dockerignore](src/.dockerignore) allows only `scripts/build/` and `config/build/` into the build context. The base image also takes the `trusted_certificates` named build context, set by the `base` include in [Taskfile.yml](Taskfile.yml) (`TRUSTED_CERTIFICATES_DIR` overrides its folder).
