# pyenv

Installs a pinned upstream [pyenv](https://github.com/pyenv/pyenv) checkout and
one or more exact CPython releases for existing Linux users. It is intended to
provide stable, absolute interpreter paths to application owners; it does
not create virtual environments or deploy applications.

## Requirements

Ubuntu 20.04, 22.04, 24.04 and 26.04 LTS are supported as build hosts. Other
Ubuntu releases are rejected explicitly. The declared users must already exist.
The role installs the build toolchain and development packages required for
CPython's SSL, SQLite, bz2, lzma, zlib, ctypes, readline, curses, Tk, UUID and
zstd-related build support. It deliberately leaves those packages installed.
The default package set is `build-essential`, `ca-certificates`, `curl`, `git`,
`libbz2-dev`, `libffi-dev`, `libgdbm-compat-dev`, `libgdbm-dev`, `liblzma-dev`,
`libncurses-dev`, `libreadline-dev`, `libsqlite3-dev`, `libssl-dev`,
`libzstd-dev`, `make`, `pkg-config`, `tk8.6-dev`, `uuid-dev`, `xz-utils`, and
`zlib1g-dev`. It follows the relevant modules in the
[CPython build guide](https://devguide.python.org/getting-started/setup-building/#install-dependencies)
and adds Git plus download/TLS tools for pyenv.

The same package names have APT candidates in the standard repositories of
all four LTS releases, so no release-specific package list is needed.
`libncurses-dev` replaces the obsolete `libncursesw5-dev`; `tk8.6-dev` works
on all four releases while the `tk-dev` metapackage is absent on 20.04.

CPython support also depends on the libraries shipped by the chosen Ubuntu
release. Ubuntu 20.04 offers libzstd 1.4.4, below CPython 3.14's minimum
1.4.5 for `compression.zstd`; the role rejects Python 3.14 and newer on 20.04
before package changes. Ubuntu 22.04 ships 1.4.8, 24.04 ships 1.5.5, and
26.04 ships 1.5.7. Builds on those releases still need runtime validation for
each requested CPython version. The role does not compile replacement system
libraries or add third-party repositories.

`pyenv_git_version` is pinned to `v2.8.7` by default, which includes the
python-build definition for CPython 3.14.8. Repeated runs converge on that
ref; changing the ref requires an explicit inventory edit. The
[upstream release](https://github.com/pyenv/pyenv/releases/tag/v2.8.7) contains
the 3.14.8 definition.

## Variables

- `pyenv_installations` (default `[]`): opt-in list of user installations.
  Every item has `user`, exact `versions` (`X.Y.Z`), and optional absolute
  `root` (default: that user's `~/.pyenv`). A user appears only once.
- `pyenv_git_repository`, `pyenv_git_version`: upstream Git source and pinned
  release/tag/commit.
- `pyenv_build_packages`: Ubuntu build prerequisites. Override only where an
  OS policy requires it.

```yaml
pyenv_installations:
  - user: app
    versions:
      - '3.14.8'
      - '3.13.11'
  - user: worker
    root: /srv/worker/pyenv
    versions:
      - '3.14.8'
```

This yields e.g. `/home/app/.pyenv/versions/3.14.8/bin/python3.14`.
No shell initialization, shims, `pyenv global`, system-Python selection, or
`update-alternatives` is used.

## Lifecycle and recovery

Existing working interpreters are verified for the exact patch version and
required standard-library modules, including `compression.zstd` on CPython
3.14+, and are not rebuilt.
Each new version is installed alongside existing versions. If a version
directory exists without its exact executable, the role fails rather than
silently deleting or overwriting it. Inspect the failed build, then explicitly
remove or repair that directory and rerun. Updating pyenv and adding/upgrading
CPython are separate, intentional inventory edits.

Use `habr.linuxhost.python_venv` only when Ansible should own an application
virtual environment. For developer-owned environments, invoke the returned
absolute interpreter directly, for example:

```sh
/home/app/.pyenv/versions/3.14.8/bin/python3.14 -m venv /home/app/site/.venv
```

The role does not manage that virtual environment, Python packages, systemd
units, users, application source, or profiles. Check mode validates input but
cannot model a fresh pyenv clone or CPython compilation.
