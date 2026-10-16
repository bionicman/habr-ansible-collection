# Packages

Utility role to declaratively manage system packages via APT. Ideal for satisfying prerequisites for various applications.

## Scope

- Setup custom APT repositories (legacy `.list` and modern `deb822`).
- Fast, bulk installation of standard packages from configured APT repositories.
- Installation of `.deb` packages from direct URLs.
- Bulk removal of packages, including unused dependencies (`autoremove`).

## Variables

- `packages_custom_repos`: List of dictionaries defining custom APT repositories (default: `[]`).
  Under the hood, this uses the `apt_repo` helper role.
- `packages_install_common`: List of base packages to install everywhere (default: `[]`).
- `packages_install_extra`: List of specific packages to install for a group/host (default: `[]`).
- `packages_install_urls`: Ordered list of direct `.deb` package entries
  (default: `[]`). Each entry is either a legacy URL/local-path string or a
  structured verified-download mapping described below.
- `packages_install_url_cache_dir`: Absolute target-side cache root for
  structured entries (default: `/var/cache/ansible/packages`). Cached artifacts
  are retained.
- `packages_remove_list`: List of package names to remove (default: `[]`).

### Direct `.deb` entries

The original string form remains supported and is passed directly to
`ansible.builtin.apt` without an intermediate download:

```yaml
packages_install_urls:
  - https://downloads.example.org/component.deb
```

Use the structured form when the artifact must be pinned and verified:

```yaml
packages_install_urls:
  - url: https://downloads.example.org/component_1.2.3_amd64.deb
    checksum: sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
    filename: component_1.2.3_amd64.deb
```

Structured entries accept exactly these fields:

- `url` (required): non-empty URL understood by `ansible.builtin.get_url`.
- `checksum` (required): lowercase `sha256:` plus the 64-character digest.
- `filename` (optional): portable basename using letters, digits, `.`, `_`, `+`,
  or `-` and ending in `.deb`; it defaults to the URL path basename after
  removing a query string or fragment.

The role downloads each structured artifact on the target, verifies its
checksum, and installs that exact cached file. Its deterministic cache path is
`<packages_install_url_cache_dir>/<sha256-of-url>/<filename>`, so distinct URLs
with the same basename do not collide. A valid unchanged artifact is not
downloaded again, cache entries are not removed implicitly, and mixed string
and mapping entries are processed in declared list order.

In check mode, the role can run `apt` against an already valid cached artifact.
When an artifact is absent or invalid, it reports the pending download/install
work without attempting to install a nonexistent or unverified file. A normal
run is required to populate a missing cache directory.

## Example

```yaml
packages_custom_repos:
  - name: "docker"
    url: "https://download.docker.com/linux/{{ ansible_distribution | lower }}"
    components: ["stable"]
    key_url: "https://download.docker.com/linux/{{ ansible_distribution | lower }}/gpg"

packages_install_common:
  - htop
  - curl

packages_install_extra:
  - nginx

packages_install_urls:
  - "https://github.com/derailed/k9s/releases/download/v0.32.4/k9s_linux_amd64.deb"
```
