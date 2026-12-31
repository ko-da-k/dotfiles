# dotfiles

## Setup

対象は Apple Silicon の Mac。Nix と mise を入れ、残りは `mise bootstrap` に任せる。
ツールの導入方法は公式を確認して入れること

1. Command Line Tools を入れる（`git` と `make` を使うため）
2. [Nix](https://nixos.org/download/) を入れ、終わったらターミナルを開き直す
3. [mise](https://mise.jdx.dev/installing-mise.html) を入れる（`~/.local/bin/mise` に置かれる）
4. このリポジトリを HTTPS で clone する。SSH 鍵はまだ要らない。`flake.nix` が参照するので、パスは変えない
5. 内容を確認してから bootstrap を起動する

   ```sh
   mise trust
   mise bootstrap --dry-run
   mise bootstrap
   ```

   初回のみ `profile`（personal/work）を尋ねられる。回答は `~/.config/chezmoi/chezmoi.toml` （このリポジトリの外・Git 管理対象外）に保存される。

6. ターミナルを開き直し、[SSH 鍵と署名](#ssh-鍵と署名)を設定する

`mise bootstrap` は `mise.toml` に従って次の順に実行する。途中で止まったら、直してから再実行すればよい。

1. `[bootstrap.packages]` の Homebrew パッケージとアプリを入れる（`brew` コマンド自体は入らない）
2. `make install-home-manager` — home-manager が chezmoi を含む必要なツールをインストールする
3. `chezmoi init --apply --source .` — dotfiles を展開する（`.chezmoiroot` により、実体は `chezmoi/` 以下）
4. `mise install` — Nushell と language toolchain をインストールする

### セットアップ済みの Mac

mise が `mise.toml` の `min_version` より古いか、`mise.toml` を trust していないと、このリポジトリ内で
mise 経由のツール（`prek` など）がエラーになる。先に次を実行する。

```sh
mise self-update
mise trust
```

手動で入れたアプリがある Mac では、`mise bootstrap` が cask の引き継ぎに失敗して止まることがある。
`mise bootstrap --skip packages` でパッケージの導入を飛ばせる。

### 責務の分担

パッケージのインストール（Nix/home-manager）と dotfiles の展開（chezmoi）は責務が分かれている。
- `home.nix` / `home/**`: Nix パッケージのインストールを管理
- `chezmoi/**`: dotfiles（symlink・テンプレート）の展開を管理
- `mise.toml`: 上の 2 つを呼び出す bootstrap と、Homebrew パッケージを管理

## SSH 鍵と署名

[Secretive](https://github.com/maxgoedjen/secretive) で鍵を管理する

| 用途 | 保護レベル | GitHub への登録 | 指定する場所 |
|---|---|---|---|
| 接続 | 認証を要求する | Authentication Key | `~/.ssh/config` の `IdentityFile` |
| 署名 | 通知 | Signing Key のみ | jj の `signing.key`, `~/.gitconfig`, `~/.gitallowedsigners` の署名鍵 |

jj は push のときに未署名の commit を 1 件ずつ署名するので、認証が必須の鍵だとその数だけ Touch ID を求められる。
そのため署名用の鍵を分けて通知だけにし、GitHub に接続できる鍵は認証を必須にする。

`~/.ssh/config` と鍵は各 Mac で管理し、このリポジトリには入れない。
Secretive のソケットがあれば、zsh が `SSH_AUTH_SOCK` をそこに向ける（`home/shell/zsh/default.nix`）。
署名はこの変数で Secretive を見つけるので、Dock から起動したアプリなど zsh を通らない環境では失敗することがある。
接続は `~/.ssh/config` の設定が効くので、その影響を受けない。

secretive のガイドに従いセットアップを完了させた後、以下の設定を行う

1. 接続を確認する

   ```sh
   ssh -T git@github.com
   ```

2. `~/.config/jj/conf.d/user.toml` に名前、メールアドレス、署名用の鍵を書く

   ```toml
   [user]
   name = "..."
   email = "..."

   [signing]
   key = "<secretiveの公開鍵のパス>"
   ```

3. HTTPS で clone したこのリポジトリの push 先を SSH に変える

   ```sh
   git remote set-url origin git@github.com:ko-da-k/dotfiles.git
   ```

署名するのは push のときだけで、その設定は `chezmoi/base/.config/jj/config.toml` にある。
`signing.key` がない Mac では、未署名の自分の commit を push できない。

既存の鍵から移るときは、接続、push、GitHub 上の署名の表示を確認し、しばらく使ってから古い公開鍵を GitHub から消す。

## Nushell

Nushell 本体は Home Manager ではなく、`chezmoi/base/.config/mise/config.toml` の
`aqua:nushell/nushell` でバージョンを管理する。バージョンを更新したら設定を反映してインストールする。

```sh
chezmoi apply
mise install
```

`config.nu` は `chezmoi/base/.config/nushell/config.nu` に置く。

## herdr plugin

`herdr-plugins/` の plugin は chezmoi で配置せず、`herdr plugin link` で登録する。
`chezmoi apply` が manifest の変更時に link する（`chezmoi/run_onchange_after_link-herdr-plugins.sh.tmpl`）。

- `agent-name`: agent の起動時に、名前が未設定なら名前を入力する popup を出す。
  `prefix+shift+a` でフォーカス中の agent の名前を変更する

## マシン固有の設定

### ツールの設定分割機能を使う

base は `symlink_` で配置し、マシン固有の設定は Git 管理外のファイルに書く。

| ツール | マシン固有の設定 | 読み込み |
|---|---|---|
| jj | `~/.config/jj/conf.d/*.toml` | キー単位でマージ |
| mise | `~/.config/mise/conf.d/*.toml` | キー単位でマージ |
| nushell | `~/.config/nushell/autoload/*.nu` | `config.nu` の後に実行 |
| ghostty | `~/.config/ghostty/config.local` | base の後に読み込み |

`mise use -g` などでツールが設定を書き換えると、repo の base が変わる。

```sh
# 例: 会社PCだけ node のバージョンを変える
mkdir -p ~/.config/mise/conf.d
cat <<'EOF' > ~/.config/mise/conf.d/local.toml
[tools]
node = "20"
EOF
```

### chezmoi-overrides を使う

設定分割に対応していないツールは、chezmoi が base と override を合成してファイルを生成する。
生成されたファイルを直接編集しても、次の `chezmoi apply` で上書きされる。

対象: VS Code の `settings.json`/`keybindings.json`,
`.config/zed/{settings,keymap}.json`, `.config/herdr/config.toml`, `.config/git/ignore`,
`.config/pnpm/{rc,config.yaml}`, `.config/uv/uv.toml`, `.config/.bunfig.toml`, `.npmrc`

`~/.config/chezmoi-overrides/` に `$HOME` からの相対パスでファイルを置くと、`chezmoi apply` で合成される。

`.claude/settings.json` は対象外。Claude Code は自分で settings.json に書き込み、プロジェクト単位の
`.claude/settings.local.json` という上書きの層も持つため、`chezmoi/base/.claude/settings.json` への symlink にしている。
マシンやプロジェクトごとの差分は各プロジェクトの `.claude/settings.local.json` に書く。

- JSON/TOML/YAML: キー単位でマージ（`chezmoi/.chezmoitemplates/merge-config`）
- プレーンテキスト: base の末尾に追記（`chezmoi/.chezmoitemplates/append-config`）

対象を増やすときは `chezmoi/<対象パス>.tmpl` から上記のテンプレートを呼ぶ。

### base にないファイル

chezmoi は source にないパスを管理しないので、直接置けばよい。

```sh
# 例: 会社PCだけで使う agent skill
mkdir -p ~/.agents/skills/company-tool
cp SKILL.md ~/.agents/skills/company-tool/SKILL.md
```

`chezmoi/agent-skills/*` は Claude Code と Codex で共有する。`chezmoi apply` が
`~/.claude/skills` と `~/.agents/skills` に skill ごとの symlink を作る
（`chezmoi/run_after_sync-agent-skills.sh.tmpl`）。repo の skill と名前が重ならなければ、
直接置いた skill は消えない。
