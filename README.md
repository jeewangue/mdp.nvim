# mdp.nvim

Companion Neovim Lua plugin for the [mdp](https://github.com/jeewangue/mdp-rs)
CLI. Spawns `mdp serve <dir>` as a backgrounded job so you can preview the
current buffer's directory in a browser while you edit.

No buffer-level live sync — on `:w`, mdbook's file watcher reloads the browser
(usually < 200 ms). If you want preview without saving, use a scratch file or
`:set autowrite`.

## Install

### lazy.nvim

```lua
{
  'jeewangue/mdp.nvim',
  build = 'cargo install --git https://github.com/jeewangue/mdp-rs --locked',
  cmd = { 'MdpOpen', 'MdpClose', 'MdpToggle', 'MdpStatus', 'MdpLog' },
  ft = { 'markdown', 'pandoc', 'markdown.pandoc' },
  keys = {
    { '<leader>mp', '<cmd>MdpToggle<cr>', desc = 'Toggle mdp preview' },
  },
  config = function()
    require('mdp').setup({
      bin = 'mdp',
      port = 3456,
      host = '127.0.0.1',
      open_browser = true,
    })
  end,
}
```

### vim-plug

```vim
Plug 'jeewangue/mdp.nvim', { 'do': 'cargo install --git https://github.com/jeewangue/mdp-rs --locked' }
```

Then in your `init.lua`:

```lua
require('mdp').setup({ open_browser = true })
```

### packer.nvim

```lua
use {
  'jeewangue/mdp.nvim',
  run = 'cargo install --git https://github.com/jeewangue/mdp-rs --locked',
  config = function()
    require('mdp').setup({ open_browser = true })
  end,
}
```

The `build` / `do` / `run` hook compiles the `mdp` Rust binary from source
and drops it in `~/.cargo/bin`. Make sure that's on your `$PATH` (asdf
users may also need `asdf reshim rust`). If you'd rather install `mdp`
yourself, skip the hook — the plugin offers an interactive `cargo
install` prompt the first time it can't find `mdp` in `$PATH`.

> **Pre-built binaries are not yet published.** Until `mdp-rs` ships
> tagged releases, the `cargo install --git` path is the supported
> bootstrap.

## Commands

| Command | Behavior |
|---|---|
| `:MdpOpen [dir]` | Start `mdp serve` on `dir` (or current buffer's dir) |
| `:MdpClose` | Stop the running job |
| `:MdpToggle` | Start if stopped, stop if running |
| `:MdpStatus` | Print current state (serving/stopped + URL) |
| `:MdpLog` | Open scratch buffer with captured `mdp serve` stdout/stderr |

## Configuration

| Field | Default | Effect |
|---|---|---|
| `bin` | `"mdp"` | Path or `$PATH`-resolved name of the mdp executable. |
| `port` | `3456` | Initial port. mdp auto-falls-back to the next free port if taken. |
| `host` | `"127.0.0.1"` | Bind address. Non-loopback requires `MDP_ALLOW_NON_LOOPBACK=1` env. |
| `open_browser` | `false` | If `true`, opens the captured URL via `vim.ui.open` once mdp prints its serving URL (so the browser lands on the actual port even after port fallback). |
| `root_finder` | `nil` | `fun(buf:integer): string?` — override how the preview root is resolved (default: dir of buffer file, fallback to cwd). |

## Notifications

`mdp.nvim` is intentionally quiet:

- One notify on `:MdpOpen` (`[mdp] starting on <dir>`)
- One notify when the URL is captured (`[mdp] serving at http://...`)
- WARN notify on non-zero exit (`run :MdpLog for details`)

Every stdout/stderr line from `mdp serve` is captured into a rolling log (max
500 lines). Open it with `:MdpLog`.

## Requirements

- Neovim 0.9+ (0.10+ for `vim.ui.open` — without it, `mdp.nvim` falls back to
  `xdg-open` when `open_browser = true`)
- `mdp` binary in `$PATH` — install via `cargo install --git https://github.com/jeewangue/mdp-rs`
- The mdbook preprocessors that `mdp install-deps` installs

## License

MIT
