#!/bin/sh
# Install this checkout without replacing an existing, unrelated configuration.
set -eu

usage() {
  cat <<'EOF'
Usage: ./install.sh [--appname NAME] [--check]

Link this checkout into the XDG config directory if needed, install plugins,
language tools and parsers, then validate them. Safe to rerun after a failure.
--appname NAME  Neovim app name (default: NVIM_APPNAME, or nvim)
--check         Check prerequisites and target path without changing anything

Requires Neovim 0.12+, git, curl, tar, unzip, Node.js/npm, Python 3 with
venv/pip, a C compiler and tree-sitter CLI. The language profile also needs
Rust/Cargo/rustfmt and a TeX distribution with latexmk/pdflatex. Installation requires internet.
System packages are not installed automatically. Do not run with sudo.
EOF
}

app=${NVIM_APPNAME:-nvim}
check=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --check) check=1; shift ;;
    --appname) [ "$#" -ge 2 ] || { usage >&2; exit 2; }; app=$2; shift 2 ;;
    *) usage >&2; exit 2 ;;
  esac
done
case "$app" in
  ''|.|..|*[!a-zA-Z0-9_.-]*) echo 'Invalid app name.' >&2; exit 2 ;;
esac

repo=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
target=${XDG_CONFIG_HOME:-$HOME/.config}/$app
if [ -e "$target" ] || [ -L "$target" ]; then
  existing=$(CDPATH= cd -- "$target" 2>/dev/null && pwd -P) || existing=
  if [ "$existing" != "$repo" ]; then
    printf 'Refusing to replace existing configuration: %s\nUse --appname with a different name.\n' "$target" >&2
    exit 1
  fi
fi

missing=0
for tool in nvim git curl tar unzip node npm python3 tree-sitter cargo rustc rustfmt latexmk pdflatex; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'Missing prerequisite: %s\n' "$tool" >&2
    missing=1
  fi
done
if ! command -v cc >/dev/null 2>&1; then
  echo 'Missing prerequisite: cc (C compiler)' >&2
  missing=1
fi
if command -v python3 >/dev/null 2>&1; then
  if ! python3 -c 'import venv, ensurepip' 2>/dev/null; then
    echo 'Python needs venv and ensurepip support for Mason Python tools.' >&2
    missing=1
  fi
fi
if [ "$missing" -ne 0 ]; then
  echo "On Gentoo, Node/npm and the CLI are: net-libs/nodejs[npm] dev-util/tree-sitter-cli" >&2
  exit 1
fi
version=$(nvim --version | sed -n '1p')
if ! printf '%s\n' "$version" | awk '
  { sub(/^NVIM v/, ""); split($0, v, "."); exit !(v[1] > 0 || v[2] >= 12) }
'; then
  printf 'Neovim 0.12+ required; found %s\n' "$version" >&2
  exit 1
fi
rust_sysroot=$(rustc --print sysroot)
rust_version=$(rustc --version | awk '{print $2}')
rust_local_sources=${XDG_DATA_HOME:-$HOME/.local/share}/$app/rust-src/$rust_version/library
if [ ! -f "$rust_sysroot/lib/rustlib/src/rust/library/std/src/lib.rs" ] &&
   [ ! -f "$rust_local_sources/std/src/lib.rs" ]; then
  echo 'Warning: Rust standard-library sources are missing; std navigation/completion will be limited.' >&2
  echo 'On Gentoo, enable the rust-src USE flag for your active dev-lang/rust or dev-lang/rust-bin package.' >&2
fi
printf 'Prerequisites OK. Configuration: %s\n' "$target"
[ "$check" -eq 0 ] || exit 0
[ -f "$repo/init.lua" ] || { echo 'Run from a BeastVim checkout.' >&2; exit 1; }
if [ ! -e "$target" ]; then
  mkdir -p "$(dirname -- "$target")"
  ln -s "$repo" "$target"
fi
export NVIM_APPNAME="$app"
export BEAST_INSTALL_ROOT="$repo"
cd "$repo"
exec nvim --clean --headless -i NONE -l "$repo/scripts/install.lua"
