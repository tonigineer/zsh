# Zsh configuration

A plugin-based Zsh setup without [oh-my-zsh](https://ohmyz.sh/), part of my [dotfiles](https://github.com/tonigineer/dotfiles).

- **Vi mode** — `jk` leaves insert mode, via [zsh-vi-mode](https://github.com/jeffreytse/zsh-vi-mode)
- **Suggestions** — `Ctrl+Space` accepts, via [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions), with [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- **Completion** — `Tab` opens a menu, matching ignores case
- **fzf** — `Ctrl+R` history, `Ctrl+T` files, `Alt+C` folders, when fzf is installed
- **Prompt** — two lines in the terminal's colors, with git status via [gitstatus](https://github.com/romkatv/gitstatus)
- **Yazi** — `y` changes to the folder Yazi quit in
- **Updates** — `update_plugins` brings every plugin to its newest commit

Requires Zsh 5.1+, Git and a [Nerd Font](https://www.nerdfonts.com/); fzf 0.48+ and [Yazi](https://github.com/sxyazi/yazi) are optional.

```sh
git clone https://github.com/tonigineer/zsh.git ~/.config/zsh
ln -s ~/.config/zsh/.zshrc ~/.zshrc
```

The four plugins clone on the first start. Tests: `zsh tests/<topic>.zsh`; [CI](.github/workflows/check.yml) runs them and shfmt on every pull request.
