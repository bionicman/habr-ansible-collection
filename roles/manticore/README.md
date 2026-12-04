# manticore

Manage Manticore Search on a single Ubuntu host. The role configures the signed
upstream APT source, installs the `manticore` bundle, optionally manages its
configuration and dictionary files, and enables and starts `manticore.service`.
It uses the package's service unit. The role-managed repository uses the
upstream `jammy` suite for Ubuntu Jammy, Noble, and Resolute on amd64 and arm64.
Use Manticore 25.13.0 or later for its configuration validator.

## Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `manticore_repository_manage` | `true` | Configure the upstream APT source. Set to `false` when the source is managed elsewhere. |
| `manticore_package_state` | `latest` | Install the latest APT candidate. Use `present` for a configuration-only pass on an already provisioned node. |
| `manticore_configuration` | `null` | Full native configuration as a string. `null` leaves the existing file under package or operator control. Managed configuration requires `searchd --check` from Manticore 25.13.0 or later. |
| `manticore_dictionary_files` | `{}` | Mapping of destination file names under `/var/lib/manticore/data/` to source files on the controller. |

## Examples

A package installation with the vendor configuration:

```yaml
- hosts: search_staging
  roles:
    - habr.linuxhost.manticore
```

Manage native configuration and deploy application dictionary files:

```yaml
- hosts: search_replicas
  serial: 1
  any_errors_fatal: true
  vars:
    manticore_package_state: present
    manticore_configuration: "{{ lookup('ansible.builtin.template', 'manticore.conf.j2') }}"
    manticore_dictionary_files:
      exceptions.txt: files/search/exceptions.txt
      stopwords.txt: files/search/stopwords.txt
      wordforms.txt: files/search/wordforms.txt
  roles:
    - habr.linuxhost.manticore
```

The playbook owns cluster formation, membership checks, data migration, and
monitoring. Before running a cluster upgrade with `latest`, check candidate
versions and replication compatibility, then verify the node has rejoined and
synced before advancing to the next one. Use a separate migration for releases
with an incompatible replication protocol or package layout.

Package or managed configuration changes restart the service after validation.
Changes to dictionary files alone do not restart it or reload tables. On a clean host,
check mode previews the APT source and skips tasks that need its package or
service. Ansible validates the candidate configuration when it writes the file
during a real run.
