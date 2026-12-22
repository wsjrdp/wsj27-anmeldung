# Development of the WSJ27 registration

This repository is the umbrella directory for the development of the registration for the
[German Contingent](https://www.worldscoutjamboree.de) to the World Scout Jamboree 2027. It is a fork
of [hitobito/development](https://github.com/hitobito/development).

`bin/setup-wsj27` clones these repositories into it:

| Directory | Repository | Version |
| --- | --- | --- |
| `hitobito/` | [wsjrdp/hitobito](https://github.com/wsjrdp/hitobito), our fork of the core | the version in [.core-comitish](.core-comitish) |
| `hitobito_wsjrdp_2027/` | [smeky42/hitobito_wsjrdp_2027](https://github.com/smeky42/hitobito_wsjrdp_2027), our wagon | `main` |
| `wsjrdp_scripts/` | [smeky42/wsjrdp_scripts](https://github.com/smeky42/wsjrdp_scripts), administration and finance scripts | `main` |

Use the branch `wsj27` of this repository. The wagon does not work with the latest version of the core
or of the upstream setup.

## Prerequisites (Linux)

- git
- [Docker Engine](https://docs.docker.com/engine/install/) with the compose plugin. Your user must be
  able to run `docker` without `sudo`, see
  [Post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/).
- [uv](https://docs.astral.sh/uv/getting-started/installation/) 0.13.17 or newer, only needed for
  `wsjrdp_scripts`
- `pg_dump` and `pg_restore` 16, matching the postgres:16 dev container. On Debian and Ubuntu, this is
  the package `postgresql-client-16`. If your release does not have it, add the
  [PostgreSQL repository](https://www.postgresql.org/download/linux/).

## Prerequisites (macOS)

```bash
brew install --cask orbstack   # Docker runtime (Docker Desktop works too)
brew install uv                # 0.13.17 or newer, only needed for wsjrdp_scripts
brew install postgresql@16     # pg_dump / pg_restore, matching the postgres:16 dev container
echo 'export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"' >> ~/.zshrc
```

## Prerequisites (Windows with WSL2)

Windows without WSL2 is not supported. Install WSL2 and Docker Desktop as described in
[Windows preparation](README.upstream.md#windows-preparation).

Run all commands in the Ubuntu terminal. Clone into the Linux file system, for
example `~/projects`, not under `/mnt/c`: Rails does not see changed files there.

In Ubuntu, install uv and the PostgreSQL tools as described for Linux above.

## Clone and start

```bash
git clone --branch wsj27 git@github.com:wsjrdp/wsj27-anmeldung.git
cd wsj27-anmeldung

# clone the core, the wagon and wsjrdp_scripts, activate the local dev overrides,
# write your user id as RAILS_UID to .env, create the docker volumes, build the images
bin/setup-wsj27

# start the app, or add --start to the command above
bin/hit up
```

Without an SSH key at GitHub, clone `https://github.com/wsjrdp/wsj27-anmeldung.git`.
`bin/setup-wsj27` then clones the other repositories over HTTPS too.

The containers run with the user id in `RAILS_UID`. A value in your shell takes
precedence over `.env`, so do not export it there.

The first start takes some minutes. It installs the gems and seeds the database.

`bin/setup-wsj27` and `bin/hit up` build the images with the docker build cache. The
script pulls a base image only if it is missing. Its options:

| Option | Effect |
| --- | --- |
| `--dev-env-id <number>` | The [number of the environment](#environments), 0 to 6 or `auto` |
| `--port-offset <number>` | The same as offset of the ports, 0 to 60000 or `auto` |
| `--worktree <name>` | Creates a [separate environment](#separate-environment-for-a-feature) |
| `--login-person <id>` | You act as this person without a login |
| `--impersonate-delay <ms>` | The wait for the impersonation button, 0 for no wait |
| `--pull` | Gets newer base images before the build |
| `--no-cache` | Builds all steps again, for example to get newer packages |
| `--no-build` | Does not use docker |
| `--start` | Starts the app at the end, like `bin/hit up` |

For a full update, run `bin/setup-wsj27 --pull --no-cache`, then `bin/hit up`.

The app runs at **http://localhost:3000**. It is served over plain HTTP, so
`https://` does not work. Mailcatcher runs at http://localhost:1080.

If a port is already in use, set another one in the (gitignored) file `.env`
and run `bin/hit up` again:

| Variable | Default |
| --- | --- |
| `DEV_RAILS_PORT` | 3000 |
| `DEV_WEBPACK_PORT` | 3035 |
| `DEV_MAILCATCHER_PORT` | 1080 |
| `DEV_SMTP_PORT` | 1025 |
| `DEV_POSTGRES_PORT` | 5432 |
| `DEV_POSTGRES_PORT_2` | none, optional second port |

The ports are open only on `127.0.0.1`. If you change a port, run
`bin/setup-wsj27` again. It writes the ports for the scripts to the (gitignored) file
`wsjrdp_scripts/config-dev.worktree.yml`. Do not edit that file, put your own values into
`config-dev.local.yml`. Without direnv, also set `RAILS_DB_PORT` for Ruby on the host.

`bin/setup-wsj27` activates the
[local dev overrides](https://github.com/smeky42/hitobito_wsjrdp_2027#local-dev-overrides-dev-only-overrides), e.g. the login bypass.
If you run the script again, it only compares the existing checkouts with the
expected versions. Then it shows which overrides are active, and you can turn
them on or off one by one. Their settings are in the (gitignored) file
`hitobito_wsjrdp_2027/config/dev_only_settings.local.yml`. The script creates it, and
`--login-person` and `--impersonate-delay` change it. Then restart the app:
`docker compose restart rails worker`.

## Environments

Up to 7 environments can run at the same time, for example the main one and some worktrees. Each has
a number. `bin/setup-wsj27` writes it to `.env` as `DEV_ENV_ID`, and the offset of all ports as
`DEV_PORT_OFFSET`:

| `DEV_ENV_ID` | `DEV_PORT_OFFSET` | App | Use |
| --- | --- | --- | --- |
| 0 | 0 | 3000 | The main environment, meant if nobody names another one |
| 1 | 10000 | 13000 | Worktrees and other checkouts |
| … | … | … | |
| 6 | 60000 | 63000 | |

With `--dev-env-id=auto`, an environment keeps its number. A new one gets the first number that no
other environment and no other program uses. If none is free, the script stops with an error. To see
the numbers, run `grep DEV_ENV_ID= .env worktrees/*/.env`.

`--port-offset` also accepts other offsets, for example 500. Such an environment has a
`DEV_PORT_OFFSET`, but no number.

## Separate environment for a feature

An environment in `worktrees/<name>` has its own containers, database and ports. It can
run at the same time as the main one:

```bash
bin/setup-wsj27 --worktree=my-feature --dev-env-id=auto
cd worktrees/my-feature
../../bin/hit up
```

The script shows the address of the app, for example http://127.0.0.1:13000 for environment 1. Do not use `localhost` for both
environments: they would share the cookies, so one login can end the other.

The directory contains a git worktree of each repository, all on the branch `my-feature`:

| Path in `worktrees/my-feature` | Content |
| --- | --- |
| `hitobito/`, `hitobito_wsjrdp_2027/`, `wsjrdp_scripts/` | The code that you work on |
| `wsj27-anmeldung/` | This repository, only for commits. The containers use `docker/` and `docker-compose.yml` of the main checkout |
| `.env` | Project name, number of the environment and ports |
| `.envrc` | Database port, test database and Python environment for the host, see [below](#ruby-and-python-on-the-host-direnv) |
| `.venv` | Points uv and editors to `wsjrdp_scripts/.venv` |
| `docker-compose.yml` | Lets `docker compose` find this environment |

`bin/hit`, `bin/agent` and `docker compose` use the environment of the directory in which
you call them. Keep `wsj27-anmeldung/.env`: without it, `docker compose` in that directory
could use the main environment.

The new database is a copy of the main one, and the settings of the overrides are copied too.
Uploaded files are not copied. To start with only the seed data, add `--no-build` to the first
run and do not run the script again before `bin/hit up`.

The scripts in `worktrees/my-feature/wsjrdp_scripts` use the database, Mailcatcher and app of this
environment. For this, `bin/setup-wsj27` writes the ports to `config-dev.worktree.yml` there. A
`config-dev.local.yml` always wins, also the one in `~/.config/wsjrdp_scripts`. So do not set ports
or `hitobito_url` in that directory. Keycloak and Mailcow are not separate.

The containers can see `worktrees/*/wsjrdp_scripts`, so do not put production secrets or
production data there.

The environments share the gems, the yarn cache and the images. So do not run `bundle clean`.

To delete the environment with its database and its git worktrees, run this in the main
checkout. It asks first, and it keeps branches with unmerged commits. Stop agents in this
environment before:

```bash
bin/worktree remove my-feature
```

`bin/worktree <name>` and `bin/worktree run <name>` are the light variant: they use the
containers of the main environment and a copy of its database.

To change `docker/` or `docker-compose.yml` itself, use a second checkout next to this one,
for example `git worktree add -b my-branch ../wsj27-second wsj27`, and run
`bin/setup-wsj27 --dev-env-id=auto` there. Its images replace those of the main environment.

## Load the production database into dev (optional)

```bash
cd wsjrdp_scripts
# put the (gitignored) config-prod.yml into wsjrdp_scripts/ (ask the team for it)
WSJRDP_SCRIPTS_CONFIG=config-prod.yml uv run tools/db_dump_and_restore_into_dev.py
```

## Ruby and Python on the host (direnv)

[.envrc](.envrc) selects Ruby, the gems of the wagon, the Python environment of `wsjrdp_scripts`, the
PostgreSQL tools and the database for commands on the host. It needs [direnv](https://direnv.net) and [rbenv](https://github.com/rbenv/rbenv).
The containers do not use it.

If direnv is installed, `bin/setup-wsj27` allows the committed version of `.envrc` and each `.envrc`
that it creates in `worktrees/<name>`. After a change, check the file and run `direnv allow`. Put your
own values into `.envrc.local`, Git ignores it.

`wsjrdp_scripts` needs [uv](https://docs.astral.sh/uv/) 0.13.17 or newer. With an older version or
without uv, `bin/setup-wsj27` skips the Python environment. Install uv and run the script again.

There is one Python environment for each checkout of the scripts, in `wsjrdp_scripts/.venv`.
`.envrc` activates it in all directories if it exists. The (gitignored) file `.venv` points uv and
editors to it without direnv. `.envrc` also sets `WSJRDP_SCRIPTS_CONFIG_DIR`, so the scripts find
their config from each directory: `uv run wsjrdp_scripts/tools/<script>.py`. They write their output
to `data/` in the current directory.

## VS Code (devcontainer)

Open `wsj27-anmeldung` in VS Code with the extension "Dev Containers", select
"Reopen in Container" and then "Hitobito WSJRDP 2027".

The devcontainer uses the same containers and the same database as `bin/hit up`,
so use only one of them at a time. It does not start the server: use "Debug
Server" in VS Code, or run `bin/rails server -b 0.0.0.0` in `hitobito`.
`wsjrdp_scripts` is hidden there. Work with the scripts outside the container.

## Emacs

See [doc/emacs/README.md](doc/emacs/README.md).

## More documentation

- [README.upstream.md](README.upstream.md) is the README of hitobito/development. Do not follow its
  section "Preparation", `bin/setup-wsj27` replaces it.
- [doc/development.md](doc/development.md) explains `bin/hit`, debugging and tests.
- [README of the wagon](https://github.com/smeky42/hitobito_wsjrdp_2027#readme) and
  [README of the scripts](https://github.com/smeky42/wsjrdp_scripts#readme).
