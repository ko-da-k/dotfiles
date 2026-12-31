.PHONY: extra

# OS のユーザー名を自動取得し、flake.nix が読む USER にも同じ値を渡す。
# 別ユーザーを対象にする場合は `make switch USERNAME=foo` で上書き可能。
USERNAME ?= $(shell whoami)
export USER := $(USERNAME)

# Nix の公式インストーラーは flakes を有効にしないので、コマンドごとに指定する。
NIX_FLAGS := --extra-experimental-features "nix-command flakes"
# flake.nix が環境変数 USER を読むため、評価するコマンドには --impure も付ける。
NIX_EVAL_FLAGS := $(NIX_FLAGS) --impure

all: install-home-manager switch gc

# https://nix-community.github.io/home-manager/index.xhtml#ch-nix-flakes
install-home-manager:
	nix build $(NIX_EVAL_FLAGS) --verbose .#homeConfigurations.$(USERNAME).activationPackage
	./result/activate
	home-manager --version

update-home-manager:
	nix flake update $(NIX_FLAGS)
	nix build $(NIX_EVAL_FLAGS) --verbose .#homeConfigurations.$(USERNAME).activationPackage
	./result/activate
	home-manager --version

build:
	home-manager build $(NIX_EVAL_FLAGS) -v --flake .#$(USERNAME)

switch:
	home-manager switch $(NIX_EVAL_FLAGS) -v --flake .#$(USERNAME)
	@echo "Next: run 'chezmoi init --apply --source .' (first time) or 'chezmoi apply' to sync dotfiles"

gc:
	nix-collect-garbage
