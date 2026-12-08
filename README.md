# Dotfiles

My personal Linux dotfiles, made for Arch/Sway, managed with [chezmoi](https://www.chezmoi.io).

## Installation

```bash
git clone dec:git/dotfiles ~/.dotfiles
mkdir -p ~/.config/chezmoi
echo 'sourceDir = "~/.dotfiles"' > ~/.config/chezmoi/chezmoi.toml
chezmoi apply
```

## Daily use

```bash
chezmoi edit --apply ~/.zshrc   # edit a file
chezmoi re-add                  # take changes made directly in $HOME back into the repo
chezmoi status                  # what differs between repo and $HOME
chezmoi update                  # git pull + apply
chezmoi cd                      # shell in the repo, to commit and push
```

Per-host differences live in `.chezmoiignore` and `*.tmpl` files, keyed on `.chezmoi.hostname`.
