# Development of the WSJRDP 2027 Registration System

This repository is the umbrella directory for the development of the
registration system for the [German
Contingent](https://www.worldscoutjamboree.de) to the World Scout
Jamboree 2027 in Poland. It is a fork of
[hitobito/development](https://github.com/hitobito/development). See
[Differences to hitobito/development](#differences-to-hitobitodevelopment)
for the larger changes.

## Quickstart

1. Install the prerequisites for [Linux](#linux), [macOS](#macos) or
   [Windows with WSL2](#windows-with-wsl2).
2. Clone this repository:

   ```bash
   git clone git@github.com:wsjrdp/wsj27-anmeldung.git
   cd wsj27-anmeldung
   ```

3. Set it up and start the app, with one of these commands:

   - **With a copy of the production database.** You need SSH access to the production server and the file
     `config-prod.yml`, ask the team for both. You also need uv and the PostgreSQL tools.

     **`config-prod.yml` contains production secrets. Save it only as
     `~/.config/wsjrdp_scripts/config-prod.yml`, never in this checkout or in `wsjrdp_scripts/`:** the
     containers and the AI agents can read all files there. If you set `XDG_CONFIG_HOME`, use
     `$XDG_CONFIG_HOME/wsjrdp_scripts` instead of `~/.config/wsjrdp_scripts`, here and below.

     ```bash
     mkdir -p ~/.config/wsjrdp_scripts
     chmod 700 ~/.config/wsjrdp_scripts
     mv ~/Downloads/config-prod.yml ~/.config/wsjrdp_scripts/    # from the place where you saved it
     chmod 600 ~/.config/wsjrdp_scripts/config-prod.yml
     ```

     Then run:

     ```bash
     bin/wsj-setup --db-from=prod --start
     ```

   - **Without production data.** The database then contains only the seed data. You can
     [copy the production database](#copy-databases-also-from-production) later.

     ```bash
     bin/wsj-setup --start
     ```

   Add `--with=all` to one of these commands to also get the [optional components](#optional-components): Keycloak as
   login server, an IMAP server with a web mail client, and Mailcow with SOGo. They need about 400 MB more memory.
   For example:

   ```bash
   bin/wsj-setup --with=all --start
   ```

   You can also add or remove them later.

The first start takes some minutes. Then the app runs at http://localhost:3000. A copy of the
production database contains personal data of real people, so do not share it. The AI agents of
`wsj agent` do not start with it. If a `config-prod.yml` is in `wsjrdp_scripts/`, `wsj setup` shows a
warning, and `wsj agent` asks before it starts.

Without an SSH key at GitHub, clone `https://github.com/wsjrdp/wsj27-anmeldung.git`. `bin/wsj-setup` then
clones the other repositories over HTTPS too.

`bin/wsj-setup` also installs the [tools](#tools-in-bin) `jq` and `yq` to `.bin` in this checkout. To skip this, add
`--no-install-tools`.

All further examples use the command `wsj`, see [The command wsj](#the-command-wsj).

## Prerequisites

| Tool | Needed for |
| --- | --- |
| git, Docker Engine 25 or newer with the compose plugin | The app |
| [uv](https://docs.astral.sh/uv/) 0.13.17 or newer | Copies of databases, `wsjrdp_scripts` |
| PostgreSQL tools 16 (`psql`, `pg_dump`, `pg_restore`) | Copies of databases |
| [direnv](https://direnv.net) | Optional, see [The command wsj](#the-command-wsj) |
| [rbenv](https://github.com/rbenv/rbenv) | Optional, [Ruby on the host](#ruby-and-python-on-the-host), for example for editors |

### Linux

- Install [Docker Engine](https://docs.docker.com/engine/install/) with the compose plugin. Your user must
  be able to run `docker` without `sudo`, see
  [Post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/).
- [Install uv](https://docs.astral.sh/uv/getting-started/installation/).
- On Debian and Ubuntu, install the package `postgresql-client-16`. If your release does not have it, add
  the [PostgreSQL repository](https://www.postgresql.org/download/linux/).

### macOS

```bash
brew install --cask orbstack   # Docker, Docker Desktop works too
brew install uv postgresql@16
```

`wsj` finds the PostgreSQL tools without a change of your `PATH`.

### Windows with WSL2

Windows without WSL2 is not supported. Install WSL2 and Docker Desktop as described in
[Windows preparation](README.upstream.md#windows-preparation).

Run all commands in the Ubuntu terminal. Clone into the Linux file system, for example `~/projects`, not
under `/mnt/c`: Rails does not see changed files there. In Ubuntu, install uv and the PostgreSQL tools as
described for Linux.

## The command wsj

`wsj` starts, stops and manages the environments. To use it without a path, select one of these ways:

- **With direnv (recommended).** [Install direnv](https://direnv.net/docs/installation.html) and
  [its hook for your shell](https://direnv.net/docs/hook.html), then open a new terminal. In each directory of
  this checkout, `wsj` is then in the `PATH`, together with
  [Ruby, Python and the database settings](#ruby-and-python-on-the-host). `bin/wsj-setup` allows `.envrc` if
  direnv is installed. After a change of `.envrc`, check the file and run `direnv allow`.
- **With a shell for this project.** `bin/wsj shell` opens your shell with the same environment. To leave
  it, run `exit`.
- **With an entry in the `PATH`.** Add the directory `.bin` of this checkout to the `PATH` in the start file of
  your shell. It contains `wsj`, `hit`, the command of upstream, and the [tools](#tools-in-bin) `jq` and `yq`.
- **Without any of them.** Write `bin/wsj` instead of `wsj`, in the main checkout.

`wsj help` shows all commands, and for example `wsj setup --help` the options of one command.

### Tools in .bin

`wsj setup` downloads fixed versions of `jq` and `yq` to `.bin`, for Linux (x86-64 and arm64) and macOS (arm64). In the
environment of `wsj`, they take precedence over versions that you installed yourself. `wsj setup --no-install-tools` skips
the installation.

`shell/tools.txt` contains the path, the URL and the SHA-256 checksum of each program. For a new tool, also add its path to
`.gitignore`. To get newer versions, run:

```bash
wsj update-tools-versions    # changes shell/tools.txt
wsj install-tools
```

The first command only uses versions that are at least 7 days old. For another age, add `--min-age-in-days=<number>`. To
update only some of the tools, add for example `--tool=jq` or `--tool=jq,yq`.

### Daily work

| Command | Effect |
| --- | --- |
| `wsj up`, `wsj down` | Start or stop the app |
| `wsj env` | Show the address and the state of the environment. `-v` also shows its web pages, `-a` shows all environments |
| `wsj ps` | Show the containers |
| `wsj rails logs` | Follow the log of the app |
| `wsj rails console` | Open the Rails console |
| `wsj rails bash` | Open a shell in a container of the app |
| `wsj test` | Run the specs of the core or the wagon |
| `wsj db console` | Open `psql` in the database |
| `wsj db copy` | [Copy a database](#copy-databases-also-from-production) |
| `wsj worktree` | Create, list or delete a [separate environment for a feature](#separate-environment-for-a-feature) |
| `wsj update-components` | Write the [components and web pages](#components-and-their-web-pages) of the environment to `docker/components.json` |
| `wsj update-accounts` | Apply changed [users and mailboxes](#users-and-mailboxes) to Keycloak and Mailcow, without the other steps of `wsj setup` |
| `wsj install-tools` | Install the [tools in `.bin`](#tools-in-bin) again if one is missing or has the wrong version |
| `wsj update-tools-versions` | Write newer versions of these tools to `shell/tools.txt` |
| `wsj agent` | Start an AI agent in its container |
| `wsj setup` | Compare the checkouts with the expected versions, install the [tools in `.bin`](#tools-in-bin), turn [overrides](#local-dev-overrides) on or off, select [optional components](#optional-components) |

After `wsj up`, the pages use the CSS and JavaScript of the last run until webpack is ready, about 15 s later.
If these files changed, the browser then reloads the page. `wsj up` shows a note about this. On the very first
start, `wsj up` waits for webpack, because the pages would show an error. `wsj up --wait` and
`wsj setup --start` always wait. If a change of the CSS or JavaScript does not appear, look for an error in
`docker compose logs webpack`.

`wsj down` stops a running background job. The job runs again after the next `wsj up`, a recurring job only at its
next regular time.

Rails runs the missing migrations when it starts. If the app already runs, for example during a `git pull`, `wsj up`
shows which migrations are missing. `wsj up --migrate` restarts the app to run them. The worker starts its jobs only
after all migrations ran.

If you change the searchable attributes of a model without a migration, or copy a database from a branch with other
ones, run `docker compose exec rails bundle exec rails search_column:build`.

For a full update of the images, run:

```bash
wsj setup --pull --no-cache
wsj up
```

### Select an environment

A command uses the environment of the current directory. To select another one, put `wt=<name>` or
`env=<number>` before the command:

```bash
wsj wt=my-feature up
wsj env=3 rails console
```

The command then runs in the directory of this environment. Relative paths start there too.

Each environment uses the `wsj` scripts of its own checkout, in a worktree those in `wsj27-anmeldung`. To test
the scripts of another worktree, add `code=<name>`, or `code=main` for the main checkout:

```bash
wsj code=my-feature setup           # the scripts of my-feature, in the current environment
wsj code=my-feature wt=main setup   # the same, in the main environment
```

### Shell completion

The tab key completes the commands, the environments, the options and the paths of `wsj`. Your shell asks the
`wsj` that you call, so the completion always fits its checkout. Without `wsj` in the `PATH`, nothing happens.

zsh, in `~/.zshrc` after `compinit`:

```zsh
compdef -e 'eval "$($~words[1] __complete zsh -- "${(@)words[1,CURRENT]}" 2>/dev/null)"' wsj
```

bash, in `~/.bashrc`:

```bash
_wsj() { eval "$("${1/#\~/$HOME}" __complete bash -- "${COMP_LINE:0:COMP_POINT}" 2>/dev/null)"; }
complete -o nospace -F _wsj wsj
```

fish, in `~/.config/fish/completions/wsj.fish`:

```fish
complete -c wsj -f -a '(eval (commandline -opc)[1] __complete fish -- (commandline -opc | string escape) (commandline -ct | string escape) 2>/dev/null | source)'
```

`wsj __complete <shell>` or `COMPLETE=<shell> wsj` shows these lines. In bash, install the package
`bash-completion` too, so that `wsj exec <program>` completes the arguments of the program.

### Add a command

`wsj <name>` runs the program `bin/wsj-<name>`. To add a command, add such an executable in any language.
`wsj help` shows its line `# Summary: ...`.

## Copy databases, also from production

`wsj db copy <from> <to>` replaces the database `<to>` with a copy of `<from>`:

```bash
wsj db copy prod wt=main               # production into the main environment
wsj db copy wt=main wt=my-feature      # the main environment into a worktree
wsj db copy env=2 env=3                # by number
wsj db copy wt=my-feature file=dumps/my-feature.dump
wsj db copy file=dumps/my-feature.dump dir=.
```

| Argument | Meaning |
| --- | --- |
| `wt=<name>` | The environment in `worktrees/<name>`. `wt=main` is the main one |
| `env=<number>` | The environment with this [number](#environments-and-ports) |
| `dir=<path>` | The environment of this directory, also of a second checkout. `dir=.` is the current one |
| `file=<path>` | A dump file. Put dumps into `dumps/`, the containers cannot see them there |
| `prod` | Production, only as `<from>`. For the access, see the [Quickstart](#quickstart) |

It shows both sides and asks before it replaces a database. `--dry-run` only shows them. After an
error, the old database stays as it was.

If the app of `<to>` runs, it is restarted: the worker stops, Rails runs the missing migrations, then the worker
starts. The command shows which migrations ran. With `--no-restart`, the app is not restarted.
`wsj agent` does not start with a database from production or from a dump file.

`wsj setup --db-from=<from>` does the same for the environment that it sets up, for example `--db-from=prod`
or `--db-from=file=dumps/my-feature.dump`.

## Separate environment for a feature

An environment in `worktrees/<name>` has its own images, containers, database and ports. It can
run at the same time as the main one:

```bash
wsj worktree new my-feature
wsj wt=my-feature up
```

The script shows the address of the app, for example http://127.0.0.1:13000. Do not use `localhost` for both
environments: they would share the cookies, so one login can end the other.

The new environment is a copy of the main one, or of the one in `--from`:

```bash
wsj worktree new my-second-feature --from=wt=my-feature
```

- The new branches start at the commits that are checked out there. Changes that are not committed are not
  copied. If a branch with the name exists, it is used as it is.
- The database, the active [overrides](#local-dev-overrides) and their settings are copied, for example the
  person of the login bypass. Uploaded files are not copied.
- The credentials of the wagon for development are copied too, see `app` in the table below.
- With [`--db-from`](#copy-databases-also-from-production), only the database comes from another place, for
  example from `prod`. With `--db-from=none`, it contains only the seed data. If the person of the login
  bypass does not exist in this database, it is set to 1.

In `worktrees/my-feature`, `wsj` uses this environment without `wt=`.

When the work is finished, delete the environment:

```bash
wsj worktree list                 # which ones are merged
wsj worktree remove my-feature    # delete one
wsj worktree prune                # delete all merged ones, and the rest of those deleted by hand
```

This deletes the containers, the images, the database, the git worktrees and the branches. It lists
what stays and what will be deleted, and asks first. A
branch with commits that are not merged stays, and branches at GitHub are never deleted. It also finds changes that were
merged with a squash or a rebase. `prune` skips environments that run or that have files that are not
committed. Stop agents in the environment before.

`wsj setup` saves the SHA-256 checksums of the files that it copied or generated. `remove` and `prune` delete these files
without a warning if they did not change, and warn if they did. To check them yourself, in the main checkout:

```bash
sha256sum -c .worktrees-config/checksums/my-feature.sha256    # or shasum -a 256 -c
```

`main.sha256` contains those of the main environment.

For an environment that is older than this list, run `wsj setup` there once. Credentials that you copied by hand are not
in the list, so the warning stays.

Do not delete `worktrees/<name>` by hand: the containers, the database and the branches would stay. If it
happened, `wsj worktree list` shows the environment as `deleted`, and `remove` or `prune` cleans up. For this,
the (gitignored) directory `.worktrees-config` contains the branch, the project name and the number of each
environment.

The directory contains a git worktree of each repository, all on the branch `my-feature`:

| Path in `worktrees/my-feature` | Content |
| --- | --- |
| `hitobito/`, `hitobito_wsjrdp_2027/`, `wsjrdp_scripts/` | The code that you work on |
| `wsj27-anmeldung/` | This repository. The containers of this environment use its `docker/` and `docker-compose.yml` |
| `.env` | Project name, number of the environment and ports |
| `.envrc` | Loads the environment for tools on the host with direnv |
| `.venv` | Points uv and editors to `wsjrdp_scripts/.venv` |
| `docker-compose.yml` | Lets `docker compose` find this environment |
| `.git` | Stops git with an error in this directory. Without it, git would use the main checkout. Run git in one of the checkouts |

Rules for these environments:

- Keep `wsj27-anmeldung/.env` and `docker-compose.override.yml` there: without them, `docker compose` in that
  directory could use the main environment.
- The environment has its own images, gems and yarn cache. The gems start as a copy, about 3 GB. All
  environments share `.claude`, `.config` and `.local` in `docker/rails/home` of the main checkout, for example
  the login of the AI agents and the history of the console.
- The scripts use the database, SMTP server and app of their environment, and its
  [Keycloak, IMAP server and Mailcow](#optional-components) if they are selected.
- The [optional components](#optional-components) and their data are copied too, except the mails. Select the parts with
  `--copy`, see below.

`--copy=<parts>` selects what a new worktree copies from `--from`, for example `--copy=all` or `--copy=db,keycloak`:

| Part | Content |
| --- | --- |
| `app` | The files under `copy` in [shell/components.yml](#components-and-their-web-pages): the credentials of the wagon for development, `config/wsjrdp_credentials.local.yml` |
| `db` | The development database. `--db-from` takes it from another place |
| `components` | The choice of `--with`, `--mail-accounts`, `--mail-quota` and `--smtp-server` |
| `keycloak` | The users and settings of Keycloak |
| `mailcow` | The mailboxes, domains and settings of Mailcow, and the calendars and contacts of SOGo |
| `mails` | The mails in all mailboxes, and the settings of Alps |

- Without `--copy`, it is everything except `mails`. `all` is everything, `none` is nothing.
- `keycloak`, `mailcow` and `mails` also select `components`, and `mails` selects `mailcow`.
- Options like `--with` take precedence over the copied choice. A component without a part in both
  environments starts empty.
- The data is a copy of the docker volumes. The services of the source pause for some seconds during the copy.

`bin/worktree <name>` and `bin/worktree run <name>` are the light variant: they use the containers of the main
environment and a copy of its database.

### Change the docker setup or wsj

Change `docker/` and `docker-compose.yml` in `worktrees/my-feature/wsj27-anmeldung`, then run `wsj up`. This does
not affect the other environments.

`wsj` also uses `bin/` and `shell/` of this directory, see [Select an environment](#select-an-environment).
These things come from the main checkout:

- `wsj worktree remove my-feature`, because a worktree cannot delete itself
- the `wsjrdp_scripts` that `wsj db copy` runs
- the gems for Ruby on the host and `.host-env.local`

- `docker-compose.worktree.yml` contains what differs from the main environment. A new service that mounts the
  code or uses an image of ours, and a new external volume need an entry there.
- After you add a port `DEV_*_PORT`, run `wsj setup`. It writes the port of this environment to `.env`.
- After a change of the base image, the copied gems may not fit. Stop the app with `wsj down` and delete them:
  `docker volume rm wsj27-anmeldung-my-feature_hitobito_bundle`. The next start installs them.
- If the branch of `wsj27-anmeldung` has no `docker-compose.worktree.yml`, the environment uses the docker setup,
  the images and the gems of the main checkout. After an update of the branch, run `wsj setup`.
- `wsj setup --pull` also updates base images like `postgres:16`. All environments use them.
- The devcontainer works only in the main checkout.

## Ruby and Python on the host

The containers have their own Ruby. For editors, `wsjrdp_scripts` and the PostgreSQL tools on the host,
[shell/host-env.sh](shell/host-env.sh) selects the versions of this project and the database of the
environment. direnv loads it in each directory. `wsj` loads it for its own commands, and you can use it for
others:

```bash
wsj exec psql --version    # run one program
wsj shell                  # open your shell with this environment
wsj shell fish             # open another shell
wsj shell bash -c 'cd hitobito_wsjrdp_2027 && bundle exec rspec spec/models'    # run a command line
wsj wt=my-feature shell    # the same for another environment
```

In `wsj shell`, the start files of your shell can still change the `PATH`. With `-c`, this applies to zsh
(`~/.zshenv`), but not to bash.

**Gems on the host:** The containers install missing gems when they start, the host does not. After a change of
the gems of the wagon, run this in the main checkout:

```bash
wsj shell bash -c 'cd hitobito_wsjrdp_2027 && bundle install'
```

**Your own values:** Put them into `.host-env.local`, with lines like `export NAME=value`. Git ignores it. It
applies to all environments, and both ways load it. Only direnv loads `.envrc.local`, use it for functions
of direnv.

**Ruby:** Install the version from `.ruby-version` with `rbenv install`.

**Python:** `wsj setup` creates the Python environment `wsjrdp_scripts/.venv` for each checkout of the scripts.
Without uv, it skips this step. Install uv and run it again. The (gitignored) file `.venv` points uv and editors
to it without direnv. The scripts find their config from each directory:
`uv run wsjrdp_scripts/tools/<script>.py`. They write their output to `data/` in the current directory.

The containers can see `wsjrdp_scripts`, also the output in `data/`. So put config files with secrets into
`~/.config/wsjrdp_scripts`, not into this checkout. This applies above all to `config-prod.yml`. If
`XDG_CONFIG_HOME` is set, the scripts use only `$XDG_CONFIG_HOME/wsjrdp_scripts` instead.

## Editors

### VS Code (devcontainer)

Open `wsj27-anmeldung` in VS Code with the extension "Dev Containers", select
"Reopen in Container" and then "Hitobito WSJRDP 2027".

The devcontainer uses the same containers and the same database as `wsj up`,
so use only one of them at a time. It does not start the server: use "Debug
Server" in VS Code, or run `bin/rails server -b 0.0.0.0` in `hitobito`.
Run the scripts of `wsjrdp_scripts` outside the container.

### Emacs

See [doc/emacs/README.md](doc/emacs/README.md).

## Reference

### Repositories

`wsj setup` clones these repositories into this one:

| Directory | Repository | Version |
| --- | --- | --- |
| `hitobito/` | [wsjrdp/hitobito](https://github.com/wsjrdp/hitobito), our fork of the core | the version in [.core-comitish](.core-comitish) |
| `hitobito_wsjrdp_2027/` | [smeky42/hitobito_wsjrdp_2027](https://github.com/smeky42/hitobito_wsjrdp_2027), our wagon | `main` |
| `wsjrdp_scripts/` | [smeky42/wsjrdp_scripts](https://github.com/smeky42/wsjrdp_scripts), administration and finance scripts | `main` |

The default branch of this repository is `wsj27`. The wagon does not work with the latest version of the core
or of the upstream setup.

### Environments and ports

Up to 7 environments can run at the same time. Each has a number, and all its ports are increased by the
number * 10000. `wsj setup` writes the number, the offset, all ports and the project name of docker compose to
`.env`. For the main environment, this is the (gitignored) file `.env` of this checkout:

| `DEV_ENV_ID` | `DEV_PORT_OFFSET` | App | Use |
| --- | --- | --- | --- |
| 0 | 0 | 3000 | The main environment, meant if nobody names another one |
| 1 | 10000 | 13000 | Worktrees and other checkouts |
| … | … | … | |
| 6 | 60000 | 63000 | |

With `--dev-env-id=auto`, an environment keeps its number. A new one gets the first number that no
other environment and no other program uses. If none is free, the script stops with an error.
`--port-offset` also accepts other offsets, for example 500. Such an environment has no number.

These are the ports of the main environment. They are open only on `127.0.0.1`:

| Variable | Default | Use |
| --- | --- | --- |
| `DEV_RAILS_PORT` | 3000 | The app. It uses plain HTTP, so `https://` does not work |
| `DEV_WEBPACK_PORT` | 3035 | Webpack |
| `DEV_MAILCATCHER_PORT` | 1080 | Mailpit or Mailcatcher, shows the mails of the app |
| `DEV_SMTP_PORT` | 1025 | SMTP of Mailpit or Mailcatcher |
| `DEV_POSTGRES_PORT` | 5432 | PostgreSQL |
| `DEV_POSTGRES_PORT_2` | none | Optional second port of PostgreSQL |
| `DEV_KEYCLOAK_PORT` | 3080 | Keycloak |
| `DEV_IMAP_PORT` | 1143 | IMAP with STARTTLS, of Dovecot or Mailcow |
| `DEV_IMAPS_PORT` | 1993 | IMAP with TLS, of Dovecot or Mailcow |
| `DEV_MAILCOW_PORT` | 3090 | Web pages and API of Mailcow, and SOGo |
| `DEV_ALPS_PORT` | 3093 | Alps, the web mail client of Dovecot |

If a port is already in use, change it in `.env`. `wsj setup` keeps your value. Then run `wsj setup` and
`wsj up` again.

`wsj setup` writes the ports for the scripts to the (gitignored) file
`wsjrdp_scripts/config-dev.worktree.yml`. Do not edit that file, put your own values into
`config-dev.local.yml`. That file always wins, also the one in `~/.config/wsjrdp_scripts`. So do not set ports
or `hitobito_url` in that directory, because it applies to all environments.

`COMPOSE_PROJECT_NAME` is a part of the names of the containers and of the volume with the database. Do not
change it, otherwise docker compose creates a new, empty database. Each checkout needs a name of its own. By default, it
is the name of the directory. If another checkout already uses it, `wsj setup` adds a number, for example
`wsj27-anmeldung-2`.

### Components and their web pages

A component is a part of an environment with one or more services of docker compose, for example the app or Mailpit.
[shell/components.yml](shell/components.yml) describes all components that an environment can have, with their web
pages. The comment in the file explains each key. To add a component, add an entry there and its services to
`docker-compose.yml`.

`wsj setup` writes two (gitignored) files with the components of the environment. They contain the same:
which components are selected, and the URLs of their pages.

| File | For |
| --- | --- |
| `docker/components.json` | Tools on the host and containers. `wsj env -v` and the [dev menu](#the-dev-menu) read it |
| `hitobito_wsjrdp_2027/config/wsj27_anmeldung_components.local.yml` | The wagon |

On the host, `WSJ_COMPONENTS_FILE` contains the path of the JSON file, with direnv and in each command of `wsj`:

```bash
wsj shell bash -c 'jq -r ".components.app.pages[0].url" "$WSJ_COMPONENTS_FILE"'
```

A selected component does not have to run. `wsj env` asks docker for this.

### The dev menu

The app, Mailpit, Mailcatcher, Alps, Mailcow and the admin console of Keycloak show the blue dev menu at the bottom
right. Its button has the number and the name of the environment, for example "WSJ27 dev 1 · my-feature". It opens the
web pages of the other selected components in the same tab, or with the icon in a new tab. Pages with `in_menu: false`
are not in it.

- The dev menu can move to each corner, and it can be minimized to a small dot. A click on the dot brings it back.
- `Hide` makes it invisible. `Ctrl+Alt+M` shows it again on each of these pages, and "Dev-Menü ein-/ausblenden" in the
  admin menu of the app.
- The settings are in the cookie `wsj_menu`. All environments with the same host share it, so all worktrees.
- In the app, the dev menu can also show and hide the admin menu, if the person who logged in is an admin.

A page can work together with the dev menu. Each (hidden) button with the attribute `data-wsj-menu-item` becomes an entry
of the menu. A click on an element with `data-wsj-menu-toggle` shows or hides it. `<html>` has the attribute
`data-wsj-menu` if the page has the dev menu.

### SMTP server

The app sends its mails to [Mailpit](https://mailpit.axllent.org). You can use
[Mailcatcher](https://mailcatcher.me) instead. It has the same ports:

```bash
wsj worktree new my-feature --smtp-server=mailcatcher    # in a new worktree
wsj setup --smtp-server=mailcatcher && wsj up            # in an existing environment
wsj setup --smtp-server=mailpit && wsj up                # back to Mailpit
```

- Each environment has its own choice. `wsj setup` writes it to `.env` as `DEV_SMTP_SERVER`, and
  `DEV_MAILCATCHER_SCALE` and `DEV_MAILPIT_SCALE` for docker compose. To change them, use `--smtp-server`.
- `wsj setup` also writes the version to `.env`. The app can read both, for example
  `ENV["DEV_SMTP_SERVER"]` = `mailpit` and `ENV["DEV_SMTP_SERVER_VERSION"]` = `1.35.1`. The version is empty until a
  setup with docker finds it.
- The service and the container have the name of the SMTP server, for example `docker compose logs mailpit`. In
  the containers, the host name is always `mailcatcher`.
- A change of the SMTP server or a restart with `wsj down` and `wsj up` deletes the received mails.
- If the page of Mailcatcher does not show a new mail, reload it.
- The API of Mailpit is different: `/api/v1/messages` instead of `/messages`.

### Optional components

An environment can also run a login server, an IMAP server with a web mail client, or Mailcow:

```bash
wsj worktree new my-feature --with=keycloak,mailcow    # in a new worktree
wsj setup --with=dovecot && wsj up                     # in an existing environment
wsj setup --with=all && wsj up                         # all of them
wsj setup --with=none && wsj up                        # back to the app alone
```

| Component | Needs | Memory without use | Content |
| --- | --- | --- | --- |
| `keycloak` | | 210 MB | Keycloak with the realm `WSJ_development` |
| `dovecot` | | 35 MB | The IMAP server of Mailcow. The web mail client Alps shows its mailboxes. Without `mailcow`, it accepts each address with each password, and creates the mailbox |
| `mailcow` | `dovecot` | 90 MB | Mailcow with its API and web pages. Only its mailboxes exist in `dovecot`, with their passwords. If `keycloak` is selected too, Mailcow uses its login, and the first login of a user creates the mailbox |
| `sogo` | `mailcow` | 65 MB | SOGo, the web mail client and calendar of Mailcow |

- The [ports](#environments-and-ports) are in `.env`. Keycloak runs at `DEV_KEYCLOAK_PORT`, admin pages with `admin` /
  `admin`. Mailcow and SOGo run at `DEV_MAILCOW_PORT`, admin pages at `/admin` with `admin` / `moohoo`, API key
  `wsj-development`. Alps runs at `DEV_ALPS_PORT`.
- `--with` also starts the needed components. It replaces the last choice, which `wsj setup` keeps in `.env` as
  `DEV_SERVICES`. A component that is no longer selected loses its containers, but its data stays.
- **No component sends mails to the internet.** The web mail clients and Mailcow give all mails to the
  [SMTP server](#smtp-server) of the environment, so look for them in Mailpit. Mails from Mailpit do not
  arrive in the mailboxes. Mailcow has no Postfix, no spam filter and no virus scanner.
- Alps and SOGo open each mailbox without a password: add `/?mailbox=<address>` to their
  address, for example http://localhost:3093/?mailbox=anmeldung@worldscoutjamboree.de. The address for SOGo is that of
  Mailcow.
- The [dev menu](#the-dev-menu) of Alps, SOGo and Mailcow also has all mailboxes. In Alps and SOGo,
  its button shows the current one, and the link to the other one opens the same mailbox. The link to the admin pages of
  Mailcow needs no password.
- These web mail clients do not log out after a time without activity. In Alps, you can set such a time in
  the settings of the mailbox. Alps opens the last
  mailbox again after its restart, but not after a logout.
- With IMAP, the user `<address>*dev@mailcow.local` with the password `dev` opens each mailbox, in Dovecot and in
  Mailcow.
- [Users and mailboxes](#users-and-mailboxes) come from two files in `shell/`.
- The containers use the addresses `http://keycloak:8080`, `http://mailcow:8000` for the API, and `dovecot:143` for
  IMAP. `wsj setup` writes the addresses and the API key to the config of the scripts.
- If `wsj setup` fails during a change of the components, correct the reason and run it again, or go back with
  `wsj setup --with=none`.
- The admin console of Keycloak signs in as `admin` by itself, once per tab. After a logout, you can use another user.
- On `127.0.0.1`, all environments share the cookies of Keycloak, SOGo and Alps. A login in one environment
  can end the login in another one.
- To delete the data of a component, run `wsj down` and delete its volumes. `docker volume ls` shows them, for example
  `wsj27-anmeldung_keycloak`.

### Users and mailboxes

`wsj setup` creates the same accounts in Keycloak, Mailcow and Dovecot. Two files describe them:

| File | Content |
| --- | --- |
| [shell/dev-accounts.yml](shell/dev-accounts.yml) | The domains with their limits, users, mailboxes and aliases, and the password `dev` for all |
| [shell/keycloak-config.yml](shell/keycloak-config.yml) | The realm of Keycloak: name, sender of the mails, lifespan of the access tokens, groups |

For your own values, create files with the same names in `~/.config/wsjrdp_scripts`, or in
`$XDG_CONFIG_HOME/wsjrdp_scripts`. They need only the different values and apply to all your environments, for example
`dev-accounts.yml`:

```yaml
domains:
  wsj.test: {max_mailboxes: 5, total_quota: 500}
users:
  ida.ist@ist.worldscoutjamboree.de:
    first_name: Ida
    last_name: Ist
    groups: [IST]
    mailbox: false
    attributes: {hitobitoId: 1234}
mailboxes:
  info@wsj.test: {name: Info, quota: 50}
aliases:
  ida.ist@ist.worldscoutjamboree.de: ida@example.org
```

- After a change, run `wsj setup && wsj up`. It changes only the entries that changed in these files, so your changes in the
  web pages stay. It deletes nothing. To start again, delete the volumes of the component.
- All containers can read these accounts. Never use a real password.
- **Users** log in with Keycloak, also in Mailcow. Without Keycloak, they log in to their mailbox directly. For a user that
  you create in Keycloak yourself, the first login in Mailcow creates the mailbox. IMAP then needs the attribute
  `mailcow_password` in Keycloak, for example `{PLAIN}dev`.
- **Mailboxes** have no user in Keycloak. `--mail-accounts` adds more to one environment, by default the `mail_accounts` in
  `config-dev.yml` of the scripts: `wsj setup --mail-accounts=scripts,me@example.org && wsj up`.
- **Quotas**: the value of the mailbox, then `--mail-quota`, for example `wsj setup --mail-quota=100` for 100 MB, then
  the default of the domain. Dovecot sends a warning to a mailbox that is 80% or 95% full, only with Mailcow.
- **Domains and aliases** exist only in Mailcow. If a limit is lower than the current use, Mailcow keeps the old limit, and
  `wsj setup` shows the reason. The scripts create mailboxes and aliases for the roles in the domains
  `units`, `ist` and `bmt.worldscoutjamboree.de`.
- `admin` in Keycloak belongs to the realm `master`. The service account of Mailcow always exists.

### Certificates

IMAP and the SMTP server Mailpit offer TLS, as in production. `wsj setup` creates one certificate for all environments in the (gitignored)
directory `.certs`. The app and the web mail clients check it with `.certs/ca.pem`. The key of this certificate
authority is deleted at once, and it is only valid for the names of our containers and `localhost`.

On the host, `imaplib` and `smtplib` of Python do not check certificates by default, so the scripts work without more
steps. For programs that check them, for example a mail client, add the authority to your system:

```bash
# macOS
security add-trusted-cert -r trustRoot -k ~/Library/Keychains/login.keychain-db .certs/ca.pem
# Debian, Ubuntu and WSL2
sudo cp .certs/ca.pem /usr/local/share/ca-certificates/wsj27.crt && sudo update-ca-certificates
```

### Local dev overrides

`wsj setup` activates the
[local dev overrides](https://github.com/smeky42/hitobito_wsjrdp_2027#local-dev-overrides-dev-only-overrides), e.g. the login bypass.
If you run it again, it shows which overrides are active, and you can turn them on or off one by one. Their
settings are in the (gitignored) file `hitobito_wsjrdp_2027/config/dev_only_settings.local.yml`. These options
change them:

| Option | Effect |
| --- | --- |
| `--login-person <id>` | You act as this person without a login |
| `--impersonate-delay <ms>` | The wait for the impersonation button, 0 for no wait |

Then restart the app. Run this in the directory of the environment, for example in `worktrees/my-feature`:

```bash
docker compose restart rails worker
```

### User id of the containers

The containers run with the user id in `RAILS_UID`. `wsj setup` writes your user id to `.env`. A value in your
shell takes precedence, so do not export it there.

## Differences to hitobito/development

These are the larger changes to the setup of [hitobito/development](https://github.com/hitobito/development):

- **Mailpit instead of Mailcatcher.** The mails of the app are in Mailpit, at the same address
  http://localhost:1080. To use Mailcatcher in an environment, run:

  ```bash
  wsj setup --smtp-server=mailcatcher && wsj up
  ```

  The environment keeps this choice. See [SMTP server](#smtp-server) for the details.

## More documentation

- [doc/our-commits.md](doc/our-commits.md) lists our changes to hitobito/development and their purpose.
- [README.upstream.md](README.upstream.md) is the README of hitobito/development. Do not follow its
  section "Preparation", `bin/wsj-setup` replaces it.
- [doc/development.md](doc/development.md) of upstream explains `hit`, debugging and tests. `wsj up` is
  `bin/hit up` there. To load a dump, use `wsj db copy`, not `bin/load_database`.
- [README of the wagon](https://github.com/smeky42/hitobito_wsjrdp_2027#readme) and
  [README of the scripts](https://github.com/smeky42/wsjrdp_scripts#readme).
