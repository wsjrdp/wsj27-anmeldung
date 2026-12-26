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

- **You may work on the host.** Do not stop there. `shell/host-env.sh` selects Ruby, the gems and the database
  for tools on the host; PostgreSQL and the application run in Docker.
- The core has no `AGENTS.md`. Read `hitobito_wsjrdp_2027/AGENTS.md` instead. Do not change
  the core.
- Run specs only as described in the `AGENTS.md` of the wagon. Do not use `db:test:prepare`: the core
  does not name the test database after the directory.
- The core uses webpacker. The service `webpack` takes the place of `assets_js` and `assets_css`.
- The setup must work on Linux, on macOS and on Windows with WSL2. On Windows, the checkout must be in
  the Linux file system, not under `/mnt/c`. Windows without WSL2 is not supported.
- Read `wsjrdp_scripts/AGENTS.md` before you work there. The scripts run on the host. The containers see this
  directory, so never put production secrets into this checkout, also not into a worktree.
- If you change `bin/wsj-setup`: it must stay POSIX sh and must not change an existing checkout, only compare
  it. It finds the overrides of the wagon by their file names: `*.rb` is an initializer, `*.rake` a task,
  `*_macos.*` is only for macOS. It shows the text of `<override>.txt` as explanation.
- **On the host, always call `bin/wsj` with its path.** Do not rely on direnv or on `wsj` in the `PATH`: not
  every user has direnv, and its hook does not run in each shell of an agent. Run it in the main checkout, and
  select a worktree with `wt=<name>`, also if your working directory is in this worktree. Run Ruby, Python and
  the PostgreSQL tools with it too, so that they use the correct versions and the correct database:

  ```bash
  bin/wsj wt=<name> up
  bin/wsj wt=<name> exec psql --version
  bin/wsj wt=<name> shell bash -c "cd hitobito_wsjrdp_2027 && bundle exec rspec spec/models"
  ```

  Use `bash -c`, not `zsh -c`: zsh reads `~/.zshenv`, which can change the `PATH`.
  Without `wt=`, the environment of the current directory is used. A path in the command starts in the
  directory of the environment. The scripts come from the checkout of this environment, or with `code=<name>`
  from another worktree.
- `bin/` contains programs, `shell/` the files that a shell or a script sources.
- The optional components (Keycloak, IMAP, web mail, Mailcow) are in `docker-compose.services.yml`, selected with
  `bin/wsj setup --with=<components>`. `README.md` has their addresses and users. For a new optional component:
  - Add it to `OPTIONAL_COMPONENTS`, `needs` and the help in `bin/wsj-setup`, with its web pages to
    `shell/components.yml`, and to `README.md`.
  - Its images need the same tag as the others there. Its services get a `profiles` entry. Add only those it needs.
  - If it has data, add its volume to `service_volumes` in `bin/wsj-setup`, so that `--copy` copies it.
  - It must never send mails to the internet: the SMTP server is `mailcatcher:1025`.
- `wsj <name>` runs `bin/wsj-<name>`. Add new commands as such a program with a line `# Summary: ...`,
  not to `bin/hit`, which belongs to upstream. `.bin/` contains only the links for the `PATH`, and the
  tools of `shell/tools.txt`.
- `bin/wsj-setup` installs `jq` and `yq` to `.bin` with `bin/wsj-install-tools`. `bin/wsj exec jq` uses this version.
  - To update them, run `bin/wsj update-tools-versions`, for some of them with `--tool=jq,yq`. Do not edit versions and
    checksums in `shell/tools.txt` yourself. Show the user the diff, then run `bin/wsj install-tools`.
  - Do not lower `--min-age-in-days` unless the user asks for it.
  - For a new tool, add one line for each platform to `shell/tools.txt`, and its path to `.gitignore`.
- `shell/components.yml` describes the components with their web pages, `docker/components.json` those of one
  environment. Tools read the JSON file at `WSJ_COMPONENTS_FILE`. For a new component or web page, change only
  `shell/components.yml`, then run `bin/wsj update-components`. Do not edit the JSON file.
- The dev menu is the blue menu in the pages of the components. It is in `docker/menu`, and its links come from
  `shell/components.yml`. `in_menu: false` hides a page in it. A new web page needs the script `menu.js` to show it.
- `shell/dev-accounts.yml` and `shell/keycloak-config.yml` describe the accounts of Keycloak, Mailcow and Dovecot.
  `docker/accounts.jq` checks and converts them to `docker/accounts.json`. Do not edit the JSON file.
  - The user can have files with the same names in `~/.config/wsjrdp_scripts`, or in
    `$XDG_CONFIG_HOME/wsjrdp_scripts`. Never read this directory. To test, set `XDG_CONFIG_HOME` to a directory of
    your own.
  - Do not add accounts of real people to the files in `shell/`.
    Ulrich, Igor, Ivana and Yvonne Iksinski are not real people. You can use these names for tests.
- Under `copy` in `shell/components.yml`, only add files that git ignores, and no secrets of production.
- If a script writes a new file that Git ignores into an environment, save its checksum with `shell/checksums.sh`. Then
  `wsj worktree remove` does not warn about it.
- Variables for tools on the host belong in `shell/host-env.sh`, not in `.envrc`: `wsj` uses them without direnv.
- There are up to 7 environments, "dev 0" to "dev 6". The number is `DEV_ENV_ID` in `.env`, and all
  ports are increased by `DEV_PORT_OFFSET` = number * 10000. If the user does not name an
  environment, they mean dev 0, the main one. A worktree is never dev 0. An environment with
  another offset has no `DEV_ENV_ID`. Create one only if the user asks for that offset.
- To create a worktree, always run this in the main checkout:

  ```bash
  bin/wsj worktree new <name>    # add --start to start the app
  ```

  It creates the git worktrees of all repositories, selects a free environment and writes
  `DEV_ENV_ID`, `DEV_PORT_OFFSET` and the ports to `worktrees/<name>/.env`. Do not use
  `git worktree add` or `bin/worktree <name>`, do not select a number yourself and do not edit these
  values. If no environment is free, tell the user. Do not remove one to get a free number.
  The command runs only on the host. Inside a container, ask the user to run it.
- Tell the user the number and the address of the environment that you use. Read the ports from its
  `.env`.
- `worktrees/<name>` has images, gems, containers and a database of its own (see `README.md`). To change
  `docker/`, `docker-compose.yml`, `bin/` or `shell/`, use a worktree: its containers and `wsj` use the files in
  `worktrees/<name>/wsj27-anmeldung`. `bin/hit`,
  `bin/agent` and `docker compose` select the environment by the current directory, so check it
  before you change or delete data. The worktree of this repository is
  `worktrees/<name>/wsj27-anmeldung`, not `development` as in the docs of upstream.
- `worktrees/<name>` itself is not a checkout. Its file `.git` stops git there with an error, so that git does not use
  the main checkout. Do not delete it. Run git in one of the checkouts.
- `bin/wsj-setup` and `bin/worktree` write `.worktrees-config/<name>`. Do not edit or delete it: `bin/wsj worktree`
  needs it to clean up if somebody deleted `worktrees/<name>` by hand.
- Run `bin/wsj worktree remove --force` only if the user asks for it. It deletes files that are not
  committed and the database.
- Do not write the version of the core into other files. Read it from `.core-comitish`.
- **NEVER commit on the main branch of a repository.** This is the default branch at GitHub, to which `origin/HEAD`
  points: `wsj27` in this repository and in `hitobito`, `main` in `hitobito_wsjrdp_2027` and `wsjrdp_scripts`. If
  `origin/HEAD` points to another branch, the rule applies to both. Check the branch before each commit. If it is
  the main branch, create a new one first.
- **NEVER move the main branch locally**: no fast-forward, no merge, no rebase, no reset, also not with `git pull`
  or `git branch -f`. Changes get there only through GitHub. Start new branches at `origin/HEAD`.
- The only exception in `hitobito_wsjrdp_2027` is the versioning: the skill `version-commit` must create the release
  commit directly on `main`. Use it only when the user asks for a release. If `main` is not up to date, the user
  updates it.
- Do not push. Give the user the command. It pushes your own branch. It pushes to the main branch only in two
  cases: for a release of the wagon, and at the end of a rebase onto a newer version of `hitobito/development`
  (see "Rebasing onto a newer upstream").

## Changing this branch

- The main branch is `wsj27`, here and in our fork at GitHub (`origin`). `main` is only an unchanged copy of
  upstream: do not commit to it and do not compare with it to find out what is merged.
- Keep the diff to upstream small. Do not reformat, rename or move upstream code.
- Do not adapt upstream docs, also not `*.upstream.md`. Setup instructions belong in `README.md`, the
  Emacs setup in `doc/emacs`, rules for agents in this file.
- Keep "Rename the README and AGENTS files of upstream" a commit of its own that only renames. Git
  finds the renames only if the same commit does not add a new `README.md` or `AGENTS.md`.
- Add a short comment where our code differs from upstream and the reason is not obvious. If the
  file cannot have one, add the reason to `doc/our-commits.md`.
- `doc/our-commits.md` lists our commits and their purpose. Update it in the same commit when you create,
  change, rename or drop a commit.
- Keep one commit per topic. Put a later change into the commit it belongs to
  (`git commit --fixup`, `git rebase --autosquash`). If that commit is already pushed, ask first.
- Commit subjects of agents end with 🤖.

## Code comments and documenting code

Comments in code mostly age poorly. Use this framework to decide how to document changes:

1. First and foremost, **make the code speak for itself**. Functions, variables and options MUST be split
   and named to be self-explanatory.
2. Add documentation to the dedicated places: the `--help` of a command, `README.md` and `doc/`.
3. Prefer commit messages to code comments, because a git blame is more telling and easier to research than
   figuring out the cross-repo code state back when a comment was written. Match the style and length of
   other, human-made commits (the ones without a `Co-Authored-By` to an agent). No figures of speech, just
   objective facts in short form. AVOID more than 1 commit line + 3 lines of commit message. In many cases
   only 1 commit line.
4. Only if the information is directly about the code being commented, only if it can't be expressed through
   the above means of documentation adequately, and only if it is relevant every single time a piece of code
   is read, forever: Only then create a comment. Even then, only include the information that isn't covered
   in the other docs locations, and don't mention the other docs locations either. If a decision is detailed
   in an issue, it will already be referenced in the commit message, so no need for rephrasing or linking.

The reason for a difference to upstream is such a case, see "Changing this branch".

**Guiding principles** for writing documentation and especially the rare comments:

- NEVER reference comments, function names or implementation locations from other files. These will be
  outdated very quickly.
- NEVER narrate, retell or even mention earlier versions or decisions from previous iterations in the
  conversation history, or how it used to be implemented. Any documentation must be written as if this was
  the first ever implementation, and understandable by anyone without any history, context or memories.
- When there are other comments in the touched files already, any new comments MUST be shorter and rarer than
  the existing ones. MAXIMUM BREVITY.

## Language of commit messages, comments and documentation

These rules apply to commit messages and to comments. For documentation, use them as guidance: a longer
sentence or an explanation is fine if it helps the reader.

- ALWAYS write in English.
- Also use English for terms that the app shows in German. This includes bookkeeping terms, role names, page
  titles and all other labels. Examples: "personal account" for Kreditor, "ledger account" for Sachkonto,
  "cost center" for Kostenstelle, "booking" for Buchung.
- Use a German term only if it has no fixed English form. Put it in quotes.
- Write simple technical English. Use ASD-STE100 Simplified Technical English as a guide. Follow its main
  rules about 80% of the time:
  - Write short sentences. Use 20 words or fewer.
  - Write one topic in each sentence.
  - Use the active voice.
  - Use the simple present or the simple past tense.
  - Use common words. Give each word one meaning only.
  - Use the same word for the same thing every time.
  - Do not use idioms, figures of speech or filler words.
  - Use "the" and "a" when they make a sentence clearer.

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

1. Get upstream and create a branch for the rebase:

   ```bash
   git fetch upstream    # bin/wsj-setup adds this remote
   git fetch origin
   git switch --no-track -c upstream-rebase origin/wsj27
   git log --oneline origin/wsj27..upstream/main
   ```

   Read the new upstream commits before you continue.
2. Run `git rebase upstream/main`. If "Upgrade to ruby 3.3" conflicts and upstream contains it,
   run `git rebase --skip`.
3. Resolve conflicts by purpose, not by side:
   - `docker/rails/Dockerfile`: keep Ruby 3.3, Node.js 16 and Bundler 2.5.22, even if upstream is
     newer. Take all other upstream changes. Check that Ruby fits `.ruby-version`.
   - `docker/mailcatcher/Dockerfile`: take upstream.
   - `mailcatcher` in `docker-compose.yml`: apply changes of the ports to `mailpit` too. A service that depends on
     `mailcatcher` also depends on `mailpit`.
   - `assets_js`, `assets_css`, `assets-entrypoint.sh`: keep them deleted. Apply general changes, for
     example mounts or environment, to `webpack` too.
   - `volumes` in `docker-compose.yml`: each service that mounts `.` must also hide `dumps`. Compare
     `.devcontainer/docker-compose.yml` with our `.devcontainer/wsjrdp_2027`: take over fixes, but no docker
     socket, no `privileged` and no second mount.
   - `ports` in `docker-compose.yml`: publish each port only on `127.0.0.1`, with a variable
     `DEV_*_PORT`. This applies to new services too. Add the variable to `README.md`.
     `bin/wsj-setup` reads the defaults from this file. `redis` has no port on the
     host, because only containers use it.
   - `bin/worktree`, `bin/_hit/test/env`, `bin/agent`: take the upstream logic, then put our part back.
     `shell/environment.sh` selects the environment. In `bin/_hit`, `HIT_ROOT_DIR` is the project directory
     for docker compose and `HIT_MAIN_DIR` the main checkout.
   - `docker-compose.worktree.yml`: each service that mounts `.` or a path with `DEV_CHECKOUT`, each image
     `wsj27-anmeldung/*` and each external volume needs an entry.
   - `working_dir` and the mount of the wagon in `docker-compose.yml` contain `DEV_CHECKOUT`. A new
     service that runs code of the core needs the same `working_dir`.
   - `docker-publish.yml` and new workflows that publish: delete them.
   - Upstream docs: take upstream. Its changes to `README.md` and `AGENTS.md` go into `*.upstream.md`
     without a conflict. Read them, because `README.md` or this file can need the same change:
     `git diff origin/wsj27 upstream-rebase -- '*.upstream.md'`
4. Look for upstream changes that merge without a conflict but do not fit. This must find nothing:

   ```bash
   git grep -nE 'ghcr\.io/hitobito|assets_(js|css)|assets-entrypoint|assets:' -- bin docker nextcloud '*.yml'
   ```

   The comments that name upstream are the only exception.
5. Compare the old and the new commits. Explain each difference to the user:

   ```bash
   git range-diff upstream/main origin/wsj27 upstream-rebase
   ```

6. Test it. Ask before you restart a running setup or replace its data:
   - `docker compose config -q` and `bash -n` for each changed script
   - `docker compose build`, `bin/wsj up`, then open http://localhost:3000 and check the log of
     `webpack`
   - `bin/wsj test core` and `bin/wsj test wsjrdp_2027`, with some specs in each. `git status` in the
     core and in the wagon must show no new changes.
7. Update `doc/our-commits.md`, and this file if a rule changed. Tell the user the push command
   (`git push --force-with-lease origin upstream-rebase:wsj27`) and that colleagues must reset their branch.
