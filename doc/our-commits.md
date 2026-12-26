# Our commits

This repository is a fork of [hitobito/development](https://github.com/hitobito/development). These are our
commits on top of it. The list helps to decide what to keep when we rebase onto a newer upstream.

`git log --oneline origin/main..wsj27` lists them. `main` is an unchanged copy of upstream.

| Commit | Purpose | Drop it when |
| --- | --- | --- |
| Upgrade to ruby 3.3 | Cherry-pick from upstream | The new base contains it |
| Rename the README and AGENTS … | Makes room for our own files | Never |
| Go back to webpacker … | Undoes upstream `9f5f1f0` and the later `assets:build_for_test` | The core uses jsbundling |
| Adapt the docker setup … | Versions, local images, specs, lockfiles, user id | Never, but check each part after a core update |
| Add our own README … | `README.md`, `AGENTS.md` and this file | Never |
| Add a devcontainer … | `.devcontainer/wsjrdp_2027` for VS Code | Never |
| Add the Emacs setup … | `doc/emacs`: ruby-lsp for the core and the wagon | Never |
| Add the command wsj … | `bin/wsj*`, `shell/`, `.bin/`: environments, worktrees, copies of databases, tools on the host. The containers see `wsjrdp_scripts` | Never |
| Give each worktree its own docker setup … | `docker-compose.worktree.yml`: images, gems, `docker/` and `docker-compose.yml` of a worktree do not affect other environments | Never |
| Use the wsj scripts of the selected environment … | `bin/wsj*`, `shell/`: a worktree uses its own version, `code=<name>` selects another one | Never |
| Add Mailpit as an alternative … | `mailpit` in `docker-compose.yml`, `--smtp-server` in `wsj setup` | Upstream uses Mailpit |
| Make Mailpit the default … | Mailcatcher is the alternative. The full version number of Mailpit gives everybody the same image. `wsj setup` also allows the `.envrc` in `worktrees/<name>/wsj27-anmeldung` | Upstream uses Mailpit. Keep the part for `.envrc` |
| Let wsj complete itself … | `wsj __complete <shell>` and `COMPLETE=<shell> wsj`, `shell/wsj-complete.sh`: zsh, bash and fish ask `wsj` for the completion | Never |
| Start the environment faster … | `bin/_hit/docker/up`, the entrypoints and the health checks: `wsj up` replaces only what changed and does not wait longer than necessary. `docker/rails/webpack-dev-server.js`, `config.ru`, `webpack_service.rb`: Rails serves the last assets from the disk while webpack starts, and never compiles them itself in development. `config.ru` also releases the database connection of the start, so that the first code reload does not wait 10 s. `worker.rb` ends at once. The bootsnap cache is on a volume. The health check of postgres uses TCP, because it runs often enough to see the temporary server of the init scripts. `wsj db copy` keeps the worker stopped until Rails has migrated | Drop the part for the assets when the core uses jsbundling. Upstream pulls its images, so it does not need the part in `up` |
| Let webpack wait for the first migrations, protect the main branches … | `docker/rails/webpack-entrypoint.sh`: without it, a new environment without a copied database shows only errors. `AGENTS.md`: agents do not commit on the default branch at GitHub and do not move it. The exceptions are the release of the wagon and the rebase onto upstream | Drop the part for webpack when the core uses jsbundling |
| Let wsj test install missing gems … | `bin/_hit/test/env`: installs missing gems and stops at the first error. The spec commands use `bundle exec` | Never |
| Start the app and webpack faster … | `docker/rails/render_erb.rb`: webpack renders its ERB files with one Rails process instead of five, and starts after Rails. The entrypoint of Rails waits for the database. `restart` of `redis` in `docker-compose.yml`, as for the other services | Our core stops using webpacker, only the part for webpack. Upstream has the `restart` of `redis` |
| Install jq and yq … | `wsj setup` runs `bin/wsj-install-tools`. It installs the tools of `shell/tools.txt` to `.bin`. `bin/wsj-update-tools-versions` looks for new versions | Never |
| Show the web pages of an environment … | `wsj env`: `-v` shows the web pages, `-a` all environments | Never |
| Describe the components of an environment … | `shell/components.yml`, `bin/wsj-update-components`: the web pages for `wsj env`, containers and the wagon, and the files that a new worktree copies. `shell/checksums.sh`: the checksums of copied and generated files. `wsj worktree remove` and `prune` warn about these files only if they changed | Never |
| Show the migrations that wsj db copy runs … | `bin/wsj-db`: compares the migrations in the database before and after the restart | Never |
| Keep the gem versions, show missing migrations … | `docker/rails/init-local-files.sh`, the entrypoints: only `rails` writes the local Gemfiles, and never an incomplete one. The others check the gems with `BUNDLE_FROZEN`. The worker waits for the migrations. `bin/wsj-up`, `shell/app.sh`: `wsj up` shows missing migrations, `--migrate` runs them. `docker/rails/migrations.sh`: the check for wsj and the containers | Upstream has the same change of the Gemfiles, only for this part |
| Show what wsj worktree remove keeps and deletes … | `bin/wsj-worktree`: `remove` and `prune` list the branches with the reason, the containers, volumes and images before the question. `bin/worktree`: reports a dropped database only if there was one | Never |
| Stop git in worktrees/<name> outside of the checkouts … | `shell/git-lock.sh`: a `.git` file without a repository. `bin/worktree` and `wsj setup` write it | Never |
| Add a menu with the web pages … | `docker/menu`: the dev menu, from `docker/components.json`, with its settings in the cookie `wsj_menu` and entries from buttons of the page. The wagon uses these for its admin menu. `docker/mailpit` puts a proxy in front of Mailpit, because Mailpit has no setting for a script of our own. Mailcatcher starts with `docker/menu/start-mailcatcher.sh`, so that its Dockerfile stays that of upstream. `docker/rails/environment_menu.rb`, `config.ru`: adds the menu to the pages of the app, so that the core and the wagon need no change | Never |
| Add Keycloak, Dovecot with Alps … | `wsj setup` creates `.certs`, `docker/certs` has a copy for the containers. Mailpit offers STARTTLS. `docker-compose.services.yml`, `--with` in `wsj setup`. `docker-compose.yml` only includes the file, to keep the diff to upstream small. The components start after the app, because Docker starts one container after the other. `docker/keycloak/prepare.sh`: a prepared database, and class data sharing. Its theme adds the menu to the admin console. The components `dovecot`, `mailcow` and `sogo`. If `keycloak` is selected too, Mailcow uses its login. One image for `dovecot` with and without Mailcow, like production. Without Mailcow, `accounts.lua` and the `mariadb` stub take the place of its database. `docker/mailcow/dockerapi.py` runs the commands in the container, so nothing needs the socket of Docker. `adapt.sh` replaces the fixed IP addresses of Mailcow and separates the address of Keycloak for the browser. `docker/webmail`: the mailboxes in the menu, Dovecot gives the list. Alps is the web mail client of `dovecot`. `docker/alps` builds a fixed commit, because Alps has no releases | Mailcow and SOGo: we use no Mailcow in production. The rest: never |
| Describe the accounts of the optional components, copy their data … | `bin/wsj-update-accounts` creates the accounts of `shell/dev-accounts.yml` with the APIs, so Keycloak, Mailcow and Dovecot have the same accounts, and a change also reaches existing data. The image of Keycloak contains only a database with the admin, for a fast start. `--copy` for new worktrees: the choice of the components, and the volumes of Keycloak, Mailcow and the mails. `--with=all` writes the names to `.env`, so a later component needs a new `--with=all` | We remove the optional components |
| Improve the dev menu and the hints for the config directory … | `docker/menu/menu.js`: the attribute `data-wsj-menu`. The admin menu of the wagon shows its entry for the dev menu only with it. `shell/components.yml`: `in_menu: false` hides the page of Webpack, because it is only a list of files. `bin/wsj-setup`, `bin/wsj-agent`, `bin/wsj-db`, `README.md`: the config directory of `wsjrdp_scripts` depends on `XDG_CONFIG_HOME` | Never |
| Give a second checkout its own project name … | `bin/wsj-setup`: without it, a second clone uses the containers and the database of the first one, because docker compose finds them by the name of the directory | Never |
| Wait for webpack on the first start … | `bin/wsj-up`: without it, the first page of a new environment shows an error. Later starts show only a note, because they can use the last CSS and JavaScript | Never |

Changes without a comment in the file:

| File | Reason |
| --- | --- |
| `.github/workflows/docker-publish.yml` (deleted) | The fork must not publish images |
| `bin/_hit/_hit`, `bin/agent` | Select the environment by the current directory. `bin/agent` uses the image name of `docker-compose.yml` |
| `bin/_hit/test/env` | Installs missing gems and stops at the first error. A new worktree has a copy of the gems, and Bundler can select newer versions |
| `bin/_hit/docker/attach` | The names of the containers depend on the environment |
| `docker/mailcatcher/Dockerfile` | Part of "Upgrade to ruby 3.3" |
| `.ruby-version`, `.rbenv-gemsets` | Ruby and the gems of the wagon for tools on the host |
| `docker/rails/init-local-files.sh` | `app/assets/builds` does not exist with webpacker |
