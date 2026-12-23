makefile := $(abspath $(lastword $(MAKEFILE_LIST)))
dotfiles := $(abspath $(dir $(makefile)))
~ := $(abspath $(dotfiles)/~)

force:

define rule.template
$(1)/% : $(2)/% force
	mkdir -p $$(@D)
	ln -snf $$< $$@
endef

rule.define = $(eval $(call rule.template,$(1),$(2)))

$(call rule.define,~,$(~))

all += zsh
zsh : ~/.zshrc ~/.zprofile

all += git
git : ~/.gitconfig

all += emacs
emacs: ~/.emacs.d/util/jetbrains-mono.el ~/.emacs.d/init.el ~/.emacs.d/custom.el ~/.emacs.d/themes/leuven-zen-theme.el ~/.emacs.d/org-templates/journal.orgcaptmpl ~/.emacs.d/themes/gruber-darker-theme.el ~/.emacs.d/util/eglot-typescript.el ~/.emacs.d/util/eglot-svelte.el

all += vim
vim : ~/.vimrc

all += tmux
tmux: ~/.tmux.conf

all += nvim
nvim : ~/.config/nvim/init.lua

all += zed
zed : ~/.config/zed/settings.json

all += claude
claude : ~/.claude/CLAUDE.md

all += codex
codex : ~/.codex/AGENTS.md

all += skills
skills : ~/.skills

all : $(all)
.PHONY: all $(all)
.DEFAULT_GOAL := all



all : $(all)
.PHONY: all $(all)
.DEFAULT_GOAL := all



