{ config, pkgs, ... }:

{
  # https://github.com/nix-community/home-manager/blob/master/modules/programs/zsh/default.nix
  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";
    shellAliases = {
      ll = "lsd -l";
      lla = "lsd -la";
      vim = "nvim";
      view = "nvim -RM";
      zg = "cd $(ghq list --full-path | fzf)";
      zp = "zoxide query --interactive | tr -d '\n' | pbcopy";
      zgp = "ghq list --full-path | fzf | tr -d '\n' | pbcopy";
      lg = "lazygit";
      k = "kubectl";
    };
    syntaxHighlighting = {
      enable = true;
    };
    autosuggestion = {
      enable = true;
    };
    completionInit = "autoload -U compinit && compinit";
    history = {
      size = 10000;
      save = 10000;
      append = true;
    };
    profileExtra = ''
      # xdg
      export XDG_CONFIG_HOME=$HOME/.config
      export XDG_CACHE_HOME=$HOME/.cache

      # brew
      eval $(/opt/homebrew/bin/brew shellenv)
    '';
    initContent = ''
      # Deduplicate PATH entries (macOS path_helper can cause duplicates)
      typeset -U path PATH

      # Edit current command line in $EDITOR (Ctrl-X Ctrl-E)
      autoload -Uz edit-command-line
      zle -N edit-command-line
      bindkey '^X^E' edit-command-line

      # Nix
      if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
        . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
      fi
      # End Nix

      # fzf
      export FZF_DEFAULT_OPTS=" \
      --color=bg+:#363a4f,bg:#24273a,spinner:#f4dbd6,hl:#ed8796 \
      --color=fg:#cad3f5,header:#ed8796,info:#c6a0f6,pointer:#f4dbd6 \
      --color=marker:#b7bdf8,fg+:#cad3f5,prompt:#c6a0f6,hl+:#ed8796 \
      --color=selected-bg:#494d64 \
      --multi"

      # Set up fzf key bindings and fuzzy completion
      source <(fzf --zsh)

      # 下のほうが優先
      export PATH=$HOME/Library/Application\ Support/JetBrains/Toolbox/script:$PATH
      export PATH=$HOME/.local/share/mise/shims:$PATH
      if command -v aqua &> /dev/null; then
        export PATH="$(aqua root-dir)/bin:$PATH"
      fi
      export PATH=$HOME/.local/google-cloud-sdk/bin:$PATH
      export PATH=$PNPM_HOME:$PATH
      export PATH=$PNPM_HOME/bin:$PATH
      export PATH=$BUN_INSTALL/bin:$PATH
      export PATH=$HOME/.krew/bin:$PATH
      export PATH=$HOME/.pub-cache/bin:$PATH
      export PATH=$HOME/go/bin:$PATH
      export PATH=$HOME/.cargo/bin:$PATH
      export PATH=$HOME/.local/bin:$PATH

      export USE_GKE_GCLOUD_AUTH_PLUGIN=true

      # zoxide
      eval "$(zoxide init zsh)"

      # herdr: pane 名を cwd の末尾 2 要素にして、分割した pane の repo を見分ける。
      # workspace の先頭 pane なら、同じ値を spaces の $cwd としても報告する
      if [[ -n "$HERDR_PANE_ID" ]] && (( $+commands[herdr] )); then
        _herdr_pane_name_from_cwd() {
          {
            local name="''${PWD:h:t}/''${PWD:t}"
            herdr pane rename "$HERDR_PANE_ID" "$name"
            local first
            first="$(herdr pane list --workspace "$HERDR_WORKSPACE_ID" | jq -r '.result.panes[0].pane_id // empty')"
            if [[ "$first" == "$HERDR_PANE_ID" ]]; then
              herdr workspace report-metadata "$HERDR_WORKSPACE_ID" --source pane-cwd --token "cwd=$name"
            fi
          } >/dev/null 2>&1 &!
        }
        autoload -Uz add-zsh-hook
        add-zsh-hook chpwd _herdr_pane_name_from_cwd
        _herdr_pane_name_from_cwd
      fi

      # Rex: タブ名 (サイドバー) を「cwd の末尾 2 要素 [branch]」にする。
      # branch は cd しなくても変わるので、chpwd ではなくプロンプトごとに
      # ターミナルのタイトル (OSC 2) として出す。branch は starship の
      # custom.jj_bookmark と同じく、jj なら最寄りの bookmark、それ以外は git の branch
      if [[ -n "$REX_BLOCK" ]]; then
        _rex_tab_title() {
          {
            local dir branch
            if [[ "$PWD" == "$HOME" ]]; then
              dir="~"
            else
              dir="''${PWD:h:t}/''${PWD:t}"
            fi
            if jj root >/dev/null 2>&1; then
              branch="$(jj log --ignore-working-copy -r 'heads(::@ & bookmarks())' --no-graph -T 'bookmarks.join(",")' --limit 1 2>/dev/null)"
            else
              branch="$(git branch --show-current 2>/dev/null)"
            fi
            print -n -- "\e]2;''${dir}''${branch:+ [$branch]}\a"
          } &!
        }
        autoload -Uz add-zsh-hook
        add-zsh-hook precmd _rex_tab_title
      fi
    '';
  };
}
