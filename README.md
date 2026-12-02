# claude-priv

Run Claude Code in a Docker container, started in your current project folder.
Login, configuration and build cache live in Docker volumes, fully separated from the host's Claude installation and configuration. This lets you use a second (e.g. personal) Claude account side by side.

> Note: If you use this on a managed company device, check first that it complies with your IT policies.

## Requirements

- macOS or Linux with Docker (Docker Desktop, Rancher Desktop, Colima, etc.)
- A Claude account with access to Claude Code

## Installation

**1. Clone, install the scripts and build the image**

```bash
git clone https://github.com/spegenau/claude-priv.git
cd claude-priv
bin/claude-priv-ctl install      # symlinks claude-priv and claude-priv-ctl into ~/.local/bin
bin/claude-priv-ctl build
```

If `~/.local/bin` is not in your `PATH`, the install command tells you what to add to `~/.zshrc` or `~/.bashrc`. Because the scripts are symlinks, a `git pull` in the repo updates them too.

> Upgrading from the older shell-function setup? Remove the `claude-priv() { … }` function from your shell config. A shell function takes precedence over the script.

<details>
<summary>Alternative: a shell function instead of the scripts</summary>

```zsh
claude-priv() {
  docker run --rm -it \
    --mount "type=bind,src=$PWD,dst=$PWD" \
    -v claude-config:/home/dev/.claude-config \
    -v cargo-target:/home/dev/target \
    -e CARGO_TARGET_DIR=/home/dev/target \
    -e GIT_USER_NAME="$(git config user.name)" \
    -e GIT_USER_EMAIL="$(git config user.email)" \
    -w "$PWD" \
    claude-priv claude "$@"
}
```

</details>

**2. Log in once**

```bash
cd ~/Projects/any-project
claude-priv
```

Open the login URL in your browser, sign in with the account you want to use, and paste the code back into the terminal. Run `/status` to check which account is active.

## Usage

```bash
cd ~/Projects/my-tool
claude-priv              # new session
claude-priv --continue   # resume last session in this folder
```

Arguments are passed straight through to `claude`. The container only sees the folder it was started in, mounted at the same path as on the host (e.g. `/Users/you/Projects/my-tool`). Claude Code files sessions, memory and trust settings by folder path, so this keeps `--continue` and `--resume` per project. `claude-priv` refuses to start from `/`, `/home/dev` (the container user's home) or system folders such as `/usr` and `/etc`, which would hide files the container needs. Without a terminal attached, the container runs without a TTY, so piping works: `echo "explain this repo" | claude-priv -p`.

### Management commands

| Command                         | What it does                                                               |
|---------------------------------|----------------------------------------------------------------------------|
| `claude-priv-ctl shell`         | Bash shell in the container, current folder at its host path              |
| `claude-priv-ctl exec <cmd…>`   | Run any command in the container, e.g. `claude-priv-ctl exec cargo test`   |
| `claude-priv-ctl build`         | Build the image (also happens automatically on first run)                  |
| `claude-priv-ctl update`        | Rebuild from scratch: latest base image, Claude Code and Rust              |
| `claude-priv-ctl status`        | Image build date, Claude Code version, volumes, env file, Git identity     |
| `claude-priv-ctl reset [--all]` | Remove the volumes (login, history, build cache); `--all` also removes the image. Asks first |
| `claude-priv-ctl install [dir]` | Symlink both scripts into `dir` (default `~/.local/bin`)                   |

Set `CLAUDE_PRIV_IMAGE` to use a different image name.

## What's in the image

| Area            | Tools                                                                                     |
|-----------------|-------------------------------------------------------------------------------------------|
| Build           | Rust (rustup), `build-essential`, `pkg-config`, `git`, `ripgrep`                          |
| Office / slides | LibreOffice (Impress, Writer, Calc) for headless rendering: `soffice --headless --convert-to pdf deck.pptx` |
| Fonts           | Liberation, Carlito (Calibri), Caladea (Cambria), DejaVu, Noto, Noto Color Emoji           |
| PDF / images    | `poppler-utils` (`pdftoppm`, `pdftotext`), ImageMagick, `qpdf`                            |
| Python          | venv at `~/.venv` (on `PATH`): `python-pptx`, `markitdown`, `Pillow`, `openpyxl`, `python-docx`, `pypdf` |
| Node.js         | Node 18 + npm, global `pptxgenjs` (`require('pptxgenjs')` works from any folder)          |

The office toolchain adds roughly 1 GB to the image. Claude can `pip install` or `npm install -g` more packages without root, but they are lost when the container exits; add them to the `Dockerfile` to keep them.

## What lives where

| Path in container          | Source                 | Contents                       |
|----------------------------|------------------------|--------------------------------|
| same path as on the host   | current folder (mount) | Project files                  |
| `/home/dev/.claude-config` | volume `claude-config` | Login, settings, history       |
| `/home/dev/target`         | volume `cargo-target`  | Rust build artifacts           |

## Good to know

- **Linux binaries:** Programs built inside the container only run on Linux. Build on the host for macOS (`cargo build --release`). That's why `target/` lives in a volume rather than in the project folder.
- **Git:** On start, the container takes `user.name` and `user.email` from the host's `git config` (as seen from the current folder, so per-repo overrides apply). Nothing else from the host's Git config is used: no credential helpers, signing keys or includes.
- **Shared folders (macOS):** By default Docker only shares `/Users`. Add projects outside of it under File Sharing/Mounts in your container runtime's settings. Folders under `Desktop`, `Documents` or iCloud Drive trigger a macOS permission prompt.
- **Updating Claude Code:** `claude-priv-ctl update`

## Troubleshooting

**"credentials could not be saved" / permission errors during builds**
The volumes were created with `root` as owner (e.g. by an older image). Remove them and log in again:

```bash
claude-priv-ctl reset
```

**`--continue` resumes a session from another project / old sessions are missing**
Older versions mounted every folder at `/workspace`, so all sessions from that time are filed together under that path and `--continue` picked whichever was newest. Current versions mount each folder at its host path, so new sessions are per project. The old ones stay in the `claude-config` volume (under `projects/-workspace`) but no longer show up in `--resume`; they can't be sorted per project automatically, since they all recorded `/workspace` as their folder.

**Login without stored credentials**
Alternatively, run `claude setup-token` inside the container and write the token to a file only you can read. `claude-priv` passes `~/.claude-priv.env` to the container automatically if it exists (set `CLAUDE_PRIV_ENV_FILE` for a different path):

```bash
echo "CLAUDE_CODE_OAUTH_TOKEN=<token>" > ~/.claude-priv.env
chmod 600 ~/.claude-priv.env
```

Never commit the token file to the repository.

**Reset everything**

```bash
claude-priv-ctl reset --all
```

## License

MIT, see [LICENSE](LICENSE).
