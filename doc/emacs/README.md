# Emacs setup for the core and the wagon

This setup gives you code navigation, RuboCop messages and specs in Emacs, for the hitobito core and
the wagon `hitobito_wsjrdp_2027` together. Emacs, Ruby and the language server run on the host.
PostgreSQL and the application run in Docker.

| File | Purpose |
| --- | --- |
| `setup-ruby-lsp.sh` | Sets up the language server. You can run it again at any time. |
| `Gemfile` | The gems of the language server. The script links it into the root of this repository. |
| `example-ruby.el` | Example for Ruby, Rails, HAML and RSpec in Emacs. |
| `example-treesit.el` | Example for tree-sitter (optional). |

## Setup

1. Run `bin/wsj-setup`, if you did not do it yet.
2. Install [rbenv](https://github.com/rbenv/rbenv) and [direnv](https://direnv.net). Install the
   Ruby version from `.ruby-version` with `rbenv install`.
3. Run `bin/wsj-setup` again if you installed direnv after the first run: the script allows
   [.envrc](../../.envrc) for direnv. With it, direnv loads [shell/host-env.sh](../../shell/host-env.sh),
   which selects Ruby, the gems and the test database. Put your own values into `.host-env.local`, Git
   ignores it.
4. Run the script:

   ```bash
   doc/emacs/setup-ruby-lsp.sh
   ```

5. Configure Emacs, see [below](#emacs-configuration).
6. Open a Ruby file of the core or the wagon. Answer the question "Import project root" with the
   **root of this repository**, not with `hitobito` or `hitobito_wsjrdp_2027`.

If you selected the wrong directory, run `M-x lsp-workspace-folders-remove`, then
`M-x lsp-workspace-folders-add` with the root of this repository, then `M-x lsp-workspace-restart`.
`M-x lsp-describe-session` shows the active directories.

## Emacs configuration

Copy `example-ruby.el` and `example-treesit.el` into your Emacs configuration, or take the parts that
you need. They use `use-package` and these packages from MELPA: `envrc`, `haml-mode`, `rspec-mode`,
`inf-ruby`, `projectile-rails`, `lsp-mode`, and `expreg` for tree-sitter.

`envrc` is necessary: it loads `.envrc` for each buffer. Without it, Emacs finds neither `ruby-lsp`
nor the database.

lsp-mode knows more than one language server for Ruby. Disable the others, so that it starts
`ruby-lsp`:

```elisp
(lsp-disabled-clients
 '((ruby-mode . (ruby-ls rubocop-ls typeprof-ls steep-ls sorbet-ls semgrep-ls))
   (ruby-ts-mode . (ruby-ls rubocop-ls typeprof-ls steep-ls sorbet-ls semgrep-ls))))
```

`example-treesit.el` activates `ruby-ts-mode`, which has better highlighting and navigation. It needs
Emacs 29 or later.

If you use Eglot, add the same language server and open the root of this repository as the project:

```elisp
(add-to-list 'eglot-server-programs '((ruby-mode ruby-ts-mode) "ruby-lsp"))
```

## Why the workspace is the root of this repository

ruby-lsp indexes the files of its workspace and all gems of the bundle. In the wagon alone it does not
find the code of the core. With the root as workspace, navigation works in both directions.

The script creates `Gemfile` (a symlink to the one in this directory), `Gemfile.lock` and `.ruby-lsp/`
in the root. Git ignores all three. RuboCop still uses the `.rubocop.yml` of the core or the wagon.

## Daily work

- **RuboCop**: the messages appear in the buffer. `C-c l = =` formats the buffer.
- **Specs**: rspec-mode runs `bundle exec rspec` on the host, with the test database of this environment.
  Create the database first with `wsj test wsjrdp_2027`. Read "Running tests" in
  `hitobito_wsjrdp_2027/AGENTS.md` before the first run.

  | Key | Runs |
  | --- | --- |
  | `C-c , v` | the file |
  | `C-c , s` | the example at the cursor |
  | `C-c , r` | the last specs again |
  | `C-c , f` | the failed specs again |

  `C-c , t` switches between the spec and the code.
- **Console**: `M-x inf-ruby-console-auto` in the core. For a `binding.pry` in the running
  application, use `wsj rails attach` in a terminal.
- **Rails navigation**: projectile-rails (`C-c r`), mainly in the core.

The add-on [ruby-lsp-rspec](https://github.com/st0012/ruby-lsp-rspec) shows the structure of a spec in
imenu and finds `let` and `subject` with `M-.`. Its buttons "Run" and "Debug" do not work here, because
they start RSpec in the root and not in the core or the wagon. Use the keys above.

## Update and troubleshooting

- **Update ruby-lsp**: `gem update ruby-lsp`. The add-ons can limit the version.
- **After a change of the gems**: run `doc/emacs/setup-ruby-lsp.sh` again, then
  `M-x lsp-workspace-restart`. To take over the gem versions of the wagon again, delete `Gemfile.lock`
  in the root first.
- **The language server does not work correctly**: delete `.ruby-lsp` in the root and run the script
  again. `M-x lsp-doctor` checks the side of Emacs.
- **Emacs does not find `ruby-lsp`**: run `M-x envrc-reload`. The environment must be active before the
  language server starts.
- **`WARN: Unresolved or ambiguous specs ... stringio`**: you can ignore it. Do not run
  `gem cleanup`: it deletes gems that the wagon needs.
