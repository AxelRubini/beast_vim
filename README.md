<div align="center">

# 🦁 BeastVim

**A Neovim config built like a product.**

Fast. Measured. Opinionated.

[![Neovim](https://img.shields.io/badge/Neovim-0.12+-57A143?logo=neovim&logoColor=white)](https://neovim.io)
[![Startup](https://img.shields.io/badge/startup-38ms_wall-success)](#performance-with-receipts)
[![Bench dashboard](https://img.shields.io/badge/bench-dashboard-blue?logo=githubpages&logoColor=white)](https://loctvl842.github.io/BeastVim/dev/bench/)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](#license)

</div>

---

## Why BeastVim?

Most Neovim configs are plugin grab-bags that get slow as they grow. BeastVim flips the model: a small, opinionated core with **built-in UI** — `statusline`, `tabline`, `explorer`, `breadcrumb`, fuzzy finder, git signs, key hint — all measured by a real benchmark suite.

- ⚡ **~38 ms wall-clock startup** (18 ms nvim-internal). Lazy-loaded, profile-tracked, regression-gated.
- 🎯 **Built-in UI, no plugin bloat.** Heavy plugins replaced by native code.
- 📊 **Latency is a tracked metric.** Real key-to-paint timings in a wezterm pane.
- 🧪 **Every component has a bench.** No "trust me, it's fast."

---

## Install

```sh
git clone https://github.com/loctvl842/BeastVim ~/.config/BeastVim
cd ~/.config/BeastVim
./install.sh --appname BeastVim
NVIM_APPNAME=BeastVim nvim
```

Optional alias:

```sh
alias bvim='NVIM_APPNAME=BeastVim nvim'
```

> Requires Neovim **0.12+**, a Nerd Font, `git`, `curl`, `tar`, `unzip`, Node.js/npm,
> Python 3 with venv/ensurepip, a C compiler (`cc`), and the `tree-sitter` CLI.
> Recommended: `ripgrep`, `fd`, a true-color terminal.

---

The installer checks prerequisites, links this checkout into the selected XDG config
location if needed, installs plugins and the tools requested by enabled language
plugins, then compiles and validates configured parsers and queries. It needs
internet access and can be rerun after failures; it does not update installed
plugins or replace an unrelated configuration. Keep the checkout in place when
installed through a symlink. Do not run the installer with `sudo`.

For an existing `~/.config/nvim` checkout, run `./install.sh` there. Use
`./install.sh --check` for a read-only prerequisite check, or `--help` for options.
`NVIM_APPNAME`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, and `XDG_STATE_HOME` are respected.
A failed installation exits nonzero and prints the failing stage; a successful
run validates package installation and query loading, not every LSP attachment.

On Gentoo, install Node.js/npm and the Treesitter CLI with:

```sh
sudo emerge --ask 'net-libs/nodejs[npm]' dev-util/tree-sitter-cli
```

## Language support

| Language | Language server | Formatting |
|---|---|---|
| C / C++ | clangd | clang-format |
| Rust | rust-analyzer | rustfmt |
| Python | basedpyright + Ruff | Ruff |
| OCaml (.ml / .mli) | ocamllsp | ocamlformat |
| LaTeX / BibTeX | Texlab | latexindent (TeX), Texlab (BibTeX) |
| Lua | lua-language-server | StyLua |

Run `./install.sh` after pulling configuration changes. Language support lives in
`lua/beast/languages.lua`; installed system tools are reused before requesting
Mason packages. JavaScript/TypeScript and the external Python wrapper are no
longer enabled. Python uses basic type checking and reads project settings rather
than ignoring every file or forcing a formatting line length.

Open a source file, then use `K` for hover, `gd` for definition, `<leader>la` for
code actions and `<leader>W` to format and save (the leader is Space).
For LaTeX, `<leader>lb` saves the file and asks Texlab to build the PDF with
`latexmk`. Builds run on demand, not on every save.

For OCaml, install opam and initialize an OCaml switch, then run
`opam install dune ocaml-lsp-server ocamlformat` in that switch. Launch Neovim
after `eval $(opam env)` so it uses the matching compiler and editor tools.
Missing OCaml editor tools fall back to Mason, which also requires opam.
Both `.ml` and `.mli` have Tree-sitter highlighting; parsers install on first use.
Use a `dune-project` or `dune-workspace` at your project root, and run
`dune build --watch` while editing for current project diagnostics.
See the [OCaml LSP setup guide](https://github.com/ocaml/ocaml-lsp#installation).

Install your actual build toolchains separately: a C/C++ compiler and build
system, Rust/Cargo plus rustfmt and the Rust library sources, and TeX Live with
latexmk and latexindent. The installer checks these prerequisites; Mason installs
editor tools, not a complete compiler or TeX distribution. Existing Gentoo tools
are reused. On Gentoo, enable the `rust-src` USE flag for the active
`dev-lang/rust` or `dev-lang/rust-bin` package to enable standard-library navigation
and completion; the installer warns when these sources are missing. See
[Gentoo rust-src](https://packages.gentoo.org/useflags/rust-src).
Alternatively, rust-analyzer also recognizes matching sources installed at
`~/.local/share/nvim/rust-src/<rustc-version>/library` (respecting the XDG data
location and app name). Sources must match the active compiler; after a compiler
upgrade, install its matching sources. The current local installation uses the
Gentoo-verified Rust 1.97.1 source archive.
For CMake projects, generate `compile_commands.json` with
`cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON` so clangd can find include
paths and compiler flags. Rust projects should contain `Cargo.toml`; Python
projects can use `pyproject.toml` / `pyrightconfig.json` and a `.venv`.

References: [clangd project setup](https://clangd.llvm.org/installation#project-setup),
[rust-analyzer](https://rust-analyzer.github.io/book/),
[Texlab configuration](https://github.com/latex-lsp/texlab/wiki/Configuration).

## Performance, with receipts

Measured on Apple Silicon, fresh clone, default settings.

| Bench | Target | **Measured** | Status |
|---|---|---|---|
| Wall-clock startup (hyperfine, 20 warm runs) | < 100 ms | **37.7 ms ± 4.8 ms** | ✅ what the user actually waits for |
| Nvim-internal startup (`--startuptime`, steady) | < 50 ms | **18.26 ms** | ✅ excludes dyld/exec |
| `statusline` render | < 1 ms | **11.5 µs** (lualine: 96.8 µs) | ✅ 8× faster |
| `tabline` render | < 1 ms | **153 µs** (bufferline: 1168 µs) | ✅ 7× faster |
| `explorer` full render | < 2 ms | **464 µs** | ✅ |
| `breadcrumb` (winbar) | < 1 ms | **69 µs cold / 1.2 µs hot** | ✅ |
| Git hunk diff (5k lines) | < 10 ms | **2.61 ms** | ✅ |
| Fuzzy match (90k items) | < 80 ms | **17.7 ms** | ✅ 4× headroom |
| Key popup open | < 5 ms | **1.53 ms** | ✅ |

Reproduce any of these:

```sh
# Startup
./scripts/bench-startup.sh

# Any individual component
nvim --clean --headless -l scripts/bench-statusline.lua

# Real key-to-paint latency in a wezterm pane
LOAD_USER_CONFIG=1 ./scripts/bench-ux.sh all
```

Full methodology, knobs, and the leak-hunting workflow:
**[DEVELOPMENT.md](./DEVELOPMENT.md)**.

Every push to `main` re-runs the startup bench in CI and appends a datapoint to the public dashboard — so regressions show up commit-by-commit:
**[loctvl842.github.io/BeastVim/dev/bench](https://loctvl842.github.io/BeastVim/dev/bench/)**.

---

## Philosophy

1. **Measure before you optimise.** Every component has a bench.
2. **Reuse Neovim primitives.** Built-in beats plugin, almost always.
3. **Lazy by default.** If it can wait, it does.
4. **One responsibility per module.** No mega-modules.

---

## License

MIT — do anything you want, attribution appreciated.

<div align="center">

Made with too much caffeine by [loctvl842](https://github.com/loctvl842).

</div>
