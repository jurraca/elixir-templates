## Elixir Templates for Nix

A set of Nix flake templates for Elixir projects.

These flakes provide a development shell and a build recipe for Mix projects under their various guises: a Mix release, a Mix project that compiles a Rust NIF, a Phoenix project, or even a desktop release of a Phoenix project.

The goal is to give developers a standard template for managing their Mix projects with Nix, and reduce the cost of maintaining build instructions for every platform for your projects.

Currently defaults to:
- Nixpkgs 26.11
- OTP 29
- Elixir 1.20

The templates pin the nixpkgs release branch (`nixos-26.11`) but do not ship a `flake.lock`, so your project resolves its own nixpkgs revision when you first run `nix` in it. Run `nix flake update` to move to a newer revision later.
**Status**: Beta. Only tested on `x86_64-linux`. Shells probably work for all architectures.

## Requirements

You'll need [Nix](https://nixos.org/download.html), and you'll need to have flakes [enabled](./enable-flakes.md). You can read more about flakes [here](https://zero-to-nix.com/concepts/flakes).

## Usage

This repo's flake exposes several templates. For example, to import the `shell` template, run:
```bash
nix flake init -t github:jurraca/elixir-templates#shell
```

This will import the `flake.nix` template located at `shell/flake.nix` to your current path as `flake.nix`. Other templates may create separate `flake.nix` and `shell.nix` files.

You can specify which template to import with the `#` at the end of the template repo location, as shown above. That's the syntax to resolve output attribute paths of a flake in Nix.

To see what templates are available, run:
```
nix flake show github:jurraca/elixir-templates
```

If you're unsure what outputs are available after you import the flake, you can run:
```bash
nix flake show .
```

#### Configuration

Once you've added a flake to your project, you'll want to configure a few things. The `flake.nix` has FIXMEs which you should address before the package can be built. The main one involves turning your Mix deps into Nix deps via the following commands:
```
# Enter a dev shell
nix develop
# nixify the deps
mix2nix > deps.nix
# make git aware of the new file
git add deps.nix
```

The rest is probably optional:
- replace-all the placeholder app name (`my-elixir-app`, `my-rust-pkg`)
- update the `version` attribute to your app version
- if attempting to build a Rust package, you'll need to fetch the cargo hash and update it
- specify the Erlang/OTP version or Elixir version you want to use

## Managing Mix dependencies: mix2nix vs deps_nix vs fetchMixDeps

The templates default to [mix2nix](https://github.com/beardedeagle/mix2nix), a binary tool that transforms your `mix.lock` into a `deps.nix` file with one Nix derivation per dependency. There are two alternatives worth knowing about, each with a genuinely different workflow:

**[deps_nix](https://github.com/code-supply/deps_nix)** — an Elixir library you add to your `mix.exs`, with a `mix deps.nix` task that generates the same kind of `deps.nix` output. Compared to mix2nix:

- Actively maintained (mix2nix is not)
- Handles git and path dependencies, which mix2nix cannot
- Can be hooked into `mix deps.get` aliases, so `deps.nix` regenerates automatically when you fetch deps
- Requires editing your `mix.exs` and adding a library dependency

**`fetchMixDeps`** — built into nixpkgs (`beamPackages.fetchMixDeps`); no tool at all. It runs `mix deps.get` against your `mix.lock` inside a single sandboxed, hash-verified derivation. Compared to the generated-`deps.nix` approach:

- Maintained by nixpkgs; no extra tool, no committed generated file
- Handles git dependencies
- One hash for the whole dependency set: every time your deps change, the next `nix build` fails with a hash mismatch and you must paste the new `got:` value into `flake.nix`. On a project with frequent dep updates, this round trip becomes the annoying part of your workflow.
- No per-dependency overrides or patches; the dep set is opaque; updating one dep re-fetches everything.

With mix2nix/deps_nix, the per-dependency hashes come from `mix.lock` itself, which Mix already maintains — so dep updates never require touching a hash in the flake. That's the main reason a generated `deps.nix` is preferred for actively developed projects, despite the extra tooling.

**Recommendation**: start with mix2nix (what the templates ship). If it chokes on a git or path dependency — or you want automatic regeneration — switch to deps_nix. Use `fetchMixDeps` only for small or rarely-updated dependency sets, where its zero-tooling simplicity outweighs the hash-update chore.

If you do switch to `fetchMixDeps`, pass its output via `mixFodDeps` (for `mixRelease`) or as a `beamDeps` entry (for `buildMix`).

## Motivation

The motivation for this project came out of seeing more projects use Elixir with Rust (for example, using NIFs via Rustler). I think this pattern will continue, and, if it's likely that we'll live in a mixed Elixir/Rust world, a few questions came up:
- how to build such projects?
- how to provide the best way for devs to get started on such a project, so they don't spend hours installing toolchains?
- how to make these builds transparent and introspect-able without extending Mix?

and some observations:
- Mix is _really_ good, and shouldn't have to be extended to work with Cargo. From a design perspective, adding functionality like this to Mix may end up over-burdening a great tool. Besides, writing custom build scripts for each project also puts more burden on the maintainer to support various platforms, and less time working on the codebase itself.
- We have to go a level of abstraction above. Are there build tools that can handle (or coordinate) both build tools, Mix and Cargo?
- Docker's usually the go-to solution, but it's overkill for developer environments. I shouldn't have to ship a whole image to recreate a multi-language dev env (or release binaries for that matter).

As one possible solution, Nix provides:
- declarative development environments
- declarative build recipes for Mix releases and libraries, with or without Rust
- a tool already used by some projects doing Rust + Elixir
- a functional-friendly language to compose and modify packages
- one-command setup (`nix develop`, `nix build`). "just works".

Hence these templates.

Feel free to create an issue for questions or comments. PRs welcome!
