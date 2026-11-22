# Go

`habr.linuxhost.golang` installs Go packages with APT on amd64 Ubuntu Focal,
Jammy, Noble, and Resolute. Gather host facts before running the role.

The default installs `golang-go` and configures the Longsleep Go Backports PPA
for the host's Ubuntu release. The repository uses HTTPS and a dedicated signing
key. Its file is named `ppa-longsleep-golang-backports.sources` on Jammy and
newer, and `ppa-longsleep-golang-backports.list` on Focal. Reconcile any existing
PPA entries with a different filename before enabling repository management.

## Variables

| Variable | Default | Description |
| --- | --- | --- |
| `golang_repository_manage` | `true` | Manage the PPA. Set to `false` to use the host's configured package sources. |
| `golang_packages` | `[golang-go]` | Ensure these APT packages are present. Set to `[]` for repository-only management. |

An already-installed unversioned package satisfies `state: present`. For a
specific Go series, select its package explicitly and ensure the package is
available from a configured source.

```yaml
roles:
  - role: habr.linuxhost.golang
    vars:
      golang_packages:
        - golang-1.27-go
```

Tasks carry the `golang` and `apt` tags. Check mode reports pending prerequisites
and defers the package check until the managed repository source file exists.
