# Redis role development notes

The role was redesigned from the historical `ansible-linuxhost` Redis roles.
Do not copy their full `redis.conf` or `sentinel.conf` templates: they freeze
upstream defaults from one Redis generation and overwrite package conffiles.

Before adding Sentinel management, test bootstrap, a normal idempotent run,
peer discovery, `SENTINEL SET`, failover, and a later Ansible run. Runtime
epochs and discovered topology must survive that last run.

In opt-in writable runtime mode, keep the Redis-owned CONFIG REWRITE target
separate from the root-owned stock file and Ansible policy fragment. Never
render a fixed replicaof into the policy fragment in this mode.

Keep exact package versions optional and expressed as complete Debian versions.
Do not derive distribution-specific package revisions from an upstream Redis
version. Apply one exact version consistently to server and Sentinel packages.

Run the local Redis contract tests with a supported Ansible Core installation.
The runner accepts `ANSIBLE_PLAYBOOK` as the absolute path to its executable
(the role Makefile changes the working directory), for example:

```sh
ANSIBLE_PLAYBOOK=/path/to/venv/bin/ansible-playbook make test-redis
```

Ansible 2.10 does not evaluate the list-valued expressions loaded from
`vars/main.yml` by `include_vars` in the package contract test; use the
collection's supported Ansible Core version for that test. The tests target
localhost only and use a mock Redis binary for Sentinel syntax validation.
