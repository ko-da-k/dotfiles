{
  description = "Home Manager configuration of ko-da-k";

  inputs = {
    # Specify the source of Home Manager and Nixpkgs.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    herdr = {
      url = "github:ogulcancelik/herdr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      herdr,
      ...
    }:
    let
      system = "aarch64-darwin";
      pkgs = import nixpkgs {
        inherit system;
        overlays = [ herdr.overlays.default ];
      };

      # OS のユーザー名はマシンによって変わるので、実行中のユーザーから取得する。
      # 環境変数を読むため --impure が必要（Makefile で付けている）
      username =
        let
          user = builtins.getEnv "USER";
        in
        if user != "" then user else throw "USER を取得できません。make を使うか、--impure を付けてください";
      homeDirectory = "/Users/${username}"; # macOS のホームディレクトリ
    in
    {
      homeConfigurations.${username} = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;

        modules = [ ./home.nix ];

        extraSpecialArgs = {
          inherit username homeDirectory;
          # ko-da-k は GitHub のアカウント名なので、OS のユーザー名とは連動しない
          dotfilesPath = "${homeDirectory}/ghq/github.com/ko-da-k/dotfiles";
        };
      };
    };
}
