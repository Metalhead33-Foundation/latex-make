# File: latex.mk
#
# Instructs make to build PDFs from latex files, with the ability of
# creating "index documents" that allow easy inclusion of directories
# (possibly recursively)
#
# Copyright (C) 2020  Daniel Sonck <daniel@sonck.nl>
# 
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

mkfile_path := $(abspath $(lastword $(MAKEFILE_LIST)))
current_dir := $(notdir $(patsubst %/,%,$(dir $(mkfile_path))))

SUFFIXES += .d

TEX_DEPS := ${current_dir}/tex-deps.pl

ALL_IMAGES := $(wildcard images/Feats/*.svg)
ALL_IMAGE_PDFS = $(subst .svg,.pdf,${ALL_IMAGES})

SOURCES:=$(shell find . -type f -name "*.tex" ! -iname 'index.tex')
INDICES:=$(shell find . -type d -name "*.tex")
DEPFILES:=$(patsubst %.tex,%.tex.d,$(SOURCES)) $(patsubst %.tex,%.tex/index.tex.d,$(INDICES))
NODEPS := clean

clean:
	find . \( -iname '*.part' -o -iname '*.d' -o -iname '*.pdf*' -o -iname '*.deps' -o -iname 'index.tex' \) -delete

ifeq (0, $(words $(findstring $(MAKECMDGOALS), $(NODEPS))))
-include ${DEPFILES}
endif

%.pdf_tex: %.svg
	@inkscape $< --export-dpi=300 --export-area-page --export-filename=$(subst .pdf_tex,.pdf,$@) --export-latex

%.tex.part: %.tex.d
	@echo "Analyzing $@: requires $<"
	@touch "$@"

%.tex.d: %.tex ${TEX_DEPS}
	@echo "Generate deps for $<"
	@${TEX_DEPS} "$@" "$<"

%/index.tex: .FORCE
	@echo "Generating index $@"
	@{ \
	  find "./$(subst index.tex,,$@)" -mindepth 1 -maxdepth 1 -iname '*.tex' -type d -printf '\\input{%p/index.tex}\n' ;\
	  find "./$(subst index.tex,,$@)" -mindepth 1 -maxdepth 1 -iname '*.tex' -type f ! -iname 'index.tex' -printf '\\input{%p}\n' ;\
	} | sed 's|\./||g' | sort > "$@.new"
	cmp -s "$@" "$@.new" || mv -f "$@.new" "$@"
	rm -f "$@.new"

${current_dir}/generated/versions.tex: .FORCE
	git pull --tags
	mkdir -p $(dir $@)
	{ \
	  echo '\begin{tabularx}{\textwidth}{c|r|lX}';\
	  echo 'Code & \multicolumn{1}{c|}{Date} & Description & \\';\
	  echo '\hline\hline';\
	  git for-each-ref --format='%(refname:lstrip=-1) & %(creatordate) & %(contents:subject) & \\' 'refs/tags/release';\
	  echo '\end{tabularx}';\
	} > "$@"


%.pdf: %.tex.part
	lualatex --shell-escape $(subst .part,,$<) < /dev/null
	lualatex --shell-escape $(subst .part,,$<) < /dev/null

.PHONY: .FORCE
.FORCE:
