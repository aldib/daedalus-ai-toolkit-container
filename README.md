# Container images

Dockerfiles for the images of this repository, built through [Taskfile.yml](../Taskfile.yml). All images start from the latest Alpine release through the [base image](#base) and run as the non-root user `10001`. They take the base image registry from `BASE_REGISTRY` and the language registries from the `*_REGISTRY_URI` variables.

```text
alpine
└── base
    ├── ci/container
    ├── ci/docs
    └── runtime/base
        └── runtime/nodejs
```

## Images

### base

[Dockerfile.base](Dockerfile.base) is the root of every other image. Image: `<namespace>/base`.

| Tool | Source |
|------|--------|
| CA certificates, plus the certificates in `trusted_certificates/` | Alpine `ca-certificates` |
| `tzdata` | Alpine package |
| `tini` (entry point) | Alpine package |
| User `app` (UID `10001`) | `adduser` |

### ci/container

[Dockerfile.ci.container](Dockerfile.ci.container) is a tool image with the tools that CI jobs use to lint, build, scan and sign container images. Image: `<namespace>/ci/container`.

| Tool | Source |
|------|--------|
| `bash`, `git`, `go-task`, `crane`, `cosign`, `docker-cli`, `docker-cli-buildx` | Alpine packages |
| `chisel`, `trivy`, `gitleaks`, `hadolint` | GitHub release binaries, verified by checksum |

The release versions are build arguments (`CHISEL_VERSION`, `TRIVY_VERSION`, `GITLEAKS_VERSION`, `HADOLINT_VERSION`). The install function is in [scripts/build/utils_sh_shell.sh](scripts/build/utils_sh_shell.sh).

### ci/docs

[Dockerfile.ci.docs](Dockerfile.ci.docs) is a tool image that renders Mermaid and [FINOS CALM](https://calm.finos.org/) diagrams as images. Image: `<namespace>/ci/docs`.

| Tool | Source |
|------|--------|
| `nodejs`, `npm`, `chromium`, `fontconfig`, Noto fonts (`font-noto`, `font-noto-cjk`, `font-noto-emoji`) | Alpine packages |
| `mmdc` (`@mermaid-js/mermaid-cli`) | npm, version `MERMAID_CLI_VERSION` |
| `calm` (`@finos/calm-cli`) | npm, version `CALM_CLI_VERSION` |

A Puppeteer configuration for Chromium is at `/usr/local/share/mermaid/puppeteer-config.json`. Use it with `mmdc -p`.

### runtime/base

[Dockerfile.runtime.base](Dockerfile.runtime.base) is the base of every runtime image. It adds no tools to the base image. Image: `<namespace>/runtime/base`.

### runtime/nodejs

[Dockerfile.runtime.nodejs](Dockerfile.runtime.nodejs) is the base of Node.js runtime images. Image: `<namespace>/runtime/nodejs`.

| Tool | Source |
|------|--------|
| `nodejs`, pinned to its major and minor version (`NODEJS_VERSION`) | Alpine package |

It sets `NODE_ENV=production`.

## Tasks

Run the tasks from the repository root with `task -t container/Taskfile.yml <task>`. Each image task validates the Dockerfile with `hadolint`, builds the image and scans it with `trivy`, in that order, after the tasks of the images it is built from.

| Task | Image | Runs first |
|------|-------|------------|
| `image:base` | base | None |
| `image:ci:container` | ci/container | `image:base` |
| `image:ci:docs` | ci/docs | `image:base` |
| `image:runtime:base` | runtime/base | `image:base` |
| `image:runtime:nodejs` | runtime/nodejs | `image:runtime:base` |
| `image:all` | Every image above | All of them |

The tasks of the shared [Taskfile.container.yml](../../taskfile/src/Taskfile.container.yml) are included once per image, under the namespaces `base`, `ci:container`, `ci:docs`, `runtime:base` and `runtime:nodejs`. Each namespace has these tasks, preset with the image's name, Dockerfile and build context:

| Task | Purpose |
|------|---------|
| `<namespace>:validate` | Lint the Dockerfile with `hadolint` and run `docker build --check`. |
| `<namespace>:build` | Build the image when its sources changed. |
| `<namespace>:scan` | Scan the image for vulnerabilities and secrets with `trivy`. |
| `<namespace>:run` | Run a container from the image. |
| `<namespace>:info`, `<namespace>:login`, `<namespace>:reduce` | Print the configuration, log in to the registry, reduce packages into a root filesystem. |

Only the `ci:docs` namespace is currently callable from the command line. The other namespaces are marked `internal` in [Taskfile.yml](../Taskfile.yml), so use the `image:*` tasks for them or remove `internal` to call them.

Run `task -t container/Taskfile.yml --list-all` to list the tasks.

## Build context

[.dockerignore](.dockerignore) allows only `scripts/build/` into the build context. The base image also takes the `trusted_certificates` named build context, set by the `base` include in [Taskfile.yml](../Taskfile.yml) (`TRUSTED_CERTIFICATES_DIR` overrides its folder).
