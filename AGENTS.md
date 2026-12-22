# Development of the WSJ27 registration

This branch adapts [hitobito/development](https://github.com/hitobito/development) to an older
hitobito core and the wagon `hitobito_wsjrdp_2027`. It is the umbrella directory for the wagon and
for `wsjrdp_scripts`, each its own git repository. `.core-comitish` contains the version of the
core. `git status`, `git log` and `git diff` here do not cover the other repositories.

If your working directory is under `/usr/src/app`, you are inside the container. Then also read
`AGENTS_DOCKER_SETUP.md`. The rules of this file take precedence over it.

`AGENTS.upstream.md` and `README.upstream.md` are the files of upstream. Do not follow
`AGENTS.upstream.md`: it forbids work on the host.

## Working here

- **You may work on the host.** Do not stop there. Ruby on the host is set up as described in
  `hitobito_wsjrdp_2027/AGENTS.md`; PostgreSQL and the application run in Docker.
- The core has no `AGENTS.md`. Read `hitobito_wsjrdp_2027/AGENTS.md` instead. Do not change
  the core.
- Run specs only as described there. Do not use `db:test:prepare`: the core does not name the test
  database after the directory.
- The core uses webpacker. The service `webpack` takes the place of `assets_js` and `assets_css`.
- The setup must work on Linux, on macOS and on Windows with WSL2. On Windows, the checkout must be in
  the Linux file system, not under `/mnt/c`. Windows without WSL2 is not supported.
- Read `wsjrdp_scripts/AGENTS.md` before you work there. The scripts run on the host. The containers
  must not see this directory, because it can contain production secrets.
- `bin/setup-wsj27` clones the core, the wagon and the scripts into a fresh checkout. It is POSIX sh
  and needs only git, and docker for the images. It pulls a base image only if it is missing. It
  must not change an existing checkout, only compare it. It finds the overrides by their file names:
  `*.rb` is an initializer, `*.rake` a task, `*_macos.*` is only for macOS. It shows the text of
  `<override>.txt` as explanation.
- There are up to 7 environments, "dev 0" to "dev 6". The number is `DEV_ENV_ID` in `.env`, and all
  ports are increased by `DEV_PORT_OFFSET` = number * 10000. If the user does not name an
  environment, they mean dev 0, the main one. A worktree is never dev 0. An environment with
  another offset has no `DEV_ENV_ID`. Create one only if the user asks for that offset.
- To create a worktree, always run this in the main checkout:

  ```bash
  bin/setup-wsj27 --worktree=<name> --dev-env-id=auto    # add --start to start the app
  ```

  It creates the git worktrees of all repositories, selects a free environment and writes
  `DEV_ENV_ID`, `DEV_PORT_OFFSET` and the ports to `worktrees/<name>/.env`. Do not use
  `git worktree add` or `bin/worktree <name>`, do not select a number yourself and do not edit these
  values. If no environment is free, tell the user. Do not remove one to get a free number.
  The command runs only on the host. Inside a container, ask the user to run it.
- Tell the user the number and the address of the environment that you use. Read the ports from its
  `.env`.
- `worktrees/<name>` has containers and a database of its own (see `README.md`). `bin/hit`,
  `bin/agent` and `docker compose` select the environment by the current directory, so check it
  before you change or delete data. The worktree of this repository is
  `worktrees/<name>/wsj27-anmeldung`, not `development` as in the docs of upstream.
- Run `bin/worktree remove --force` only if the user asks for it. It deletes files that are not
  committed and the database.
- Do not write the version of the core into other files. Read it from `.core-comitish`.
- Do not push. Give the user the command.

## Changing this branch

- Keep the diff to upstream small. Do not reformat, rename or move upstream code.
- Do not adapt upstream docs, also not `*.upstream.md`. Setup instructions belong in `README.md`, the
  Emacs setup in `doc/emacs`, rules for agents in this file.
- Keep "Rename the README and AGENTS files of upstream" a commit of its own that only renames. Git
  finds the renames only if the same commit does not add a new `README.md` or `AGENTS.md`.
- Add a short comment where our code differs from upstream and the reason is not obvious. If the
  file cannot have one, add the reason to the table below.
- Keep one commit per topic. Put a later change into the commit it belongs to
  (`git commit --fixup`, `git rebase --autosquash`). If that commit is already pushed, ask first.
- Commit subjects of agents end with 🤖.

## Our commits

`git log --oneline origin/main..wsj27` lists them. `main` is an unchanged copy of upstream.

| Commit | Purpose | Drop it when |
| --- | --- | --- |
| Upgrade to ruby 3.3 | Cherry-pick from upstream | The new base contains it |
| Rename the README and AGENTS … | Makes room for our own files | Never |
| Go back to webpacker … | Undoes upstream `9f5f1f0` and the later `assets:build_for_test` | The core uses jsbundling |
| Adapt the docker setup … | Versions, local images, specs, lockfiles, user id | Never, but check each part after a core update |
| Add our own README … | `README.md` and this file | Never |
| Add a devcontainer … | `.devcontainer/wsjrdp_2027` for VS Code | Never |
| Add the Emacs setup … | `doc/emacs`: ruby-lsp for the core and the wagon | Never |

Changes without a comment in the file:

| File | Reason |
| --- | --- |
| `.github/workflows/docker-publish.yml` (deleted) | The fork must not publish images |
| `bin/agent` | Uses the image name of `docker-compose.yml` |
| `.ruby-version`, `.rbenv-gemsets` | Ruby and the gems of the wagon for tools on the host |
| `docker/rails/init-local-files.sh` | `app/assets/builds` does not exist with webpacker |

## Cherry-picking from upstream

Use `git cherry-pick -x <commit>`. If the commit changes `README.md` or `AGENTS.md`, there is a
conflict. Keep our files and apply the change to the files of upstream:

```bash
git checkout --ours README.md AGENTS.md
git add README.md AGENTS.md
git diff <commit>~ <commit> -- README.md AGENTS.md |
  sed -E 's#(README|AGENTS)\.md#\1.upstream.md#g' | git apply --3way
git cherry-pick --continue
```

## Rebasing onto a newer upstream

Only when the user asks for it. The working tree must be clean.

1. Get upstream and keep the old state:

   ```bash
   git fetch upstream    # bin/setup-wsj27 adds this remote
   git branch wsj27-before-rebase wsj27
   git log --oneline wsj27..upstream/main
   ```

   Read the new upstream commits before you continue.
2. Run `git rebase upstream/main wsj27`. If "Upgrade to ruby 3.3" conflicts and upstream contains it,
   run `git rebase --skip`.
3. Resolve conflicts by purpose, not by side:
   - `docker/rails/Dockerfile`: keep Ruby 3.3, Node.js 16 and Bundler 2.5.22, even if upstream is
     newer. Take all other upstream changes. Check that Ruby fits `.ruby-version`.
   - `docker/mailcatcher/Dockerfile`: take upstream.
   - `assets_js`, `assets_css`, `assets-entrypoint.sh`: keep them deleted. Apply general changes, for
     example mounts or environment, to `webpack` too.
   - `volumes` in `docker-compose.yml`: each service that mounts `.` must also hide `wsjrdp_scripts`,
     like `dumps`. Compare `.devcontainer/docker-compose.yml` with our `.devcontainer/wsjrdp_2027`:
     take over fixes, but no docker socket, no `privileged` and no second mount.
   - `ports` in `docker-compose.yml`: publish each port only on `127.0.0.1`, with a variable
     `DEV_*_PORT`. This applies to new services too. Add the variable to `README.md`.
     `bin/setup-wsj27` reads the defaults from this file. `redis` has no port on the
     host, because only containers use it.
   - `bin/worktree`, `bin/_hit/test/env`, `bin/agent`: take the upstream logic, then put our part back.
     `bin/_environment` selects the environment. In `bin/_hit`, `HIT_ROOT_DIR` is the project directory
     for docker compose and `HIT_MAIN_DIR` the main checkout.
   - `working_dir` and the mount of the wagon in `docker-compose.yml` contain `DEV_CHECKOUT`. A new
     service that runs code of the core needs the same `working_dir`.
   - `docker-publish.yml` and new workflows that publish: delete them.
   - Upstream docs: take upstream. Its changes to `README.md` and `AGENTS.md` go into `*.upstream.md`
     without a conflict. Read them, because `README.md` or this file can need the same change:
     `git diff wsj27-before-rebase wsj27 -- '*.upstream.md'`
4. Look for upstream changes that merge without a conflict but do not fit. This must find nothing:

   ```bash
   git grep -nE 'ghcr\.io/hitobito|assets_(js|css)|assets-entrypoint|assets:' -- bin docker nextcloud '*.yml'
   ```

   The comments that name upstream are the only exception.
5. Compare the old and the new commits. Explain each difference to the user:

   ```bash
   git range-diff upstream/main wsj27-before-rebase wsj27
   ```

6. Test it. Ask before you restart a running setup or replace its data:
   - `docker compose config -q` and `bash -n` for each changed script
   - `docker compose build`, `bin/hit up`, then open http://localhost:3000 and check the log of
     `webpack`
   - `bin/hit test core` and `bin/hit test wsjrdp_2027`, with some specs in each. `git status` in the
     core and in the wagon must show no new changes.
7. Update this file if a rule or a reason changed. Tell the user the push command
   (`git push --force-with-lease origin wsj27`) and that colleagues must reset their branch.
