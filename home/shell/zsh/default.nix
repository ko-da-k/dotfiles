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
      # mise bootstrap で入れた Mac には brew コマンドがないので、PATH だけを通す
      if [ -x /opt/homebrew/bin/brew ]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
      else
        export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"
      fi
    '';
    initContent = ''
      # Deduplicate PATH entries (macOS path_helper can cause duplicates)
      typeset -U path PATH

      # Edit current command line in $EDITOR (Ctrl-X Ctrl-E)
      autoload -Uz edit-command-line
      zle -N edit-command-line
      bindkey '^X^E' edit-command-line

      # ghostty は ctrl+tab / ctrl+shift+tab で CSI u (herdr の workspace 移動用) を送る。
      # herdr の外の zsh では何もしないようにして、"9;5u" などが入力されるのを防ぐ
      bindkey -s '\e[9;5u' ""
      bindkey -s '\e[9;6u' ""

      # Nix
      if [ -e '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh' ]; then
        . '/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'
      fi
      # End Nix

      # Secretive の SSH agent を使う。入れていない Mac では既存の agent のままにする
      if [[ -S "$HOME/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh" ]]; then
        export SSH_AUTH_SOCK="$HOME/Library/Containers/com.maxgoedjen.Secretive.SecretAgent/Data/socket.ssh"
      fi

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

      # タブ名・pane 名に出す repo 名。サブディレクトリにいても repo 名だけを出す。
      #   jj : 元 repo 名。default 以外の workspace なら「repo@workspace」
      #   git: toplevel のディレクトリ名
      #   それ以外: 何も出さない (呼び出し側で cwd を出す)
      # secondary workspace の .jj/repo は元 repo の .jj/repo を指すパスを書いたファイル
      _repo_label() {
        local ws root repo_dir
        if root="$(jj --ignore-working-copy workspace root 2>/dev/null)"; then
          if [[ -f "$root/.jj/repo" ]]; then
            repo_dir="$(<"$root/.jj/repo")"
            [[ "$repo_dir" == /* ]] || repo_dir="$root/.jj/$repo_dir"
            root="''${repo_dir:A:h:h}"
          fi
          ws="$(jj --ignore-working-copy workspace list -T 'if(self.current_workspace(), self.name())' 2>/dev/null)"
          if [[ -n "$ws" && "$ws" != default ]]; then
            print -r -- "''${root:t}@$ws"
          else
            print -r -- "''${root:t}"
          fi
        elif root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
          print -r -- "''${root:t}"
        fi
      }

      # herdr: pane 名を repo 名 (jj の workspace なら「repo@workspace」) にして、
      # 分割した pane の repo を見分ける。repo 外では cwd の末尾 2 要素にする。
      # workspace の先頭 pane なら、同じ値を spaces の $cwd としても報告する
      if [[ -n "$HERDR_PANE_ID" ]] && (( $+commands[herdr] )); then
        _herdr_pane_name_from_cwd() {
          {
            local name
            name="$(_repo_label)"
            [[ -n "$name" ]] || name="''${PWD:h:t}/''${PWD:t}"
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

      # Rex: タブ名 (サイドバー) を「repo 名 [branch]」にする。
      # branch は cd しなくても変わるので、chpwd ではなくプロンプトごとに
      # ターミナルのタイトル (OSC 2) として出す。branch は starship の
      # custom.jj_bookmark と同じく、jj なら最寄りの bookmark、それ以外は git の branch。
      # repo 名は jj の workspace なら「repo@workspace」、repo 外では cwd の末尾 2 要素
      if [[ -n "$REX_BLOCK" ]]; then
        _rex_tab_title() {
          {
            local dir branch
            dir="$(_repo_label)"
            if [[ -n "$dir" ]]; then
              :
            elif [[ "$PWD" == "$HOME" ]]; then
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
