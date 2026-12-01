# claude-priv

Run Claude Code in a Docker container, started in your current project folder.
Login, configuration and build cache live in Docker volumes, fully separated from the host's Claude installation and configuration. This lets you use a second (e.g. personal) Claude account side by side.

> Note: If you use this on a managed company device, check first that it complies with your IT policies.

## Requirements

- macOS or Linux with Docker (Docker Desktop, Rancher Desktop, Colima, etc.)
- A Claude account with access to Claude Code

## Installation

**1. Build the image**

```bash
git clone https://github.com/spegenau/claude-priv.git
cd claude-priv
docker build -t claude-priv .
```

**2. Add a shell function** (to `~/.zshrc` or `~/.bashrc`):

```zsh
claude-priv() {
  docker run --rm -it \
    -v "$PWD":/workspace \
    -v claude-config:/home/dev/.claude-config \
    -v cargo-target:/home/dev/target \
    -e CARGO_TARGET_DIR=/home/dev/target \
    -w /workspace \
    claude-priv claude "$@"
}
```

Then run `source ~/.zshrc` or open a new terminal.

**3. Log in once**

```bash
cd ~/Projects/any-project
claude-priv
```

Open the login URL in your browser, sign in with the account you want to use, and paste the code back into the terminal. Run `/status` to check which account is active.

## Usage

```bash
cd ~/Projects/my-tool
claude-priv              # new session
claude-priv --continue   # resume last session
```

Arguments are passed straight through to `claude`. The container only sees the folder it was started in.

## What lives where

| Path in container          | Source                 | Contents                       |
|----------------------------|------------------------|--------------------------------|
| `/workspace`               | current folder (mount) | Project files                  |
| `/home/dev/.claude-config` | volume `claude-config` | Login, settings, history       |
| `/home/dev/target`         | volume `cargo-target`  | Rust build artifacts           |

## Good to know

- **Linux binaries:** Programs built inside the container only run on Linux. Build on the host for macOS (`cargo build --release`). That's why `target/` lives in a volume rather than in the project folder.
- **Git:** The container does not use the host's Git config. Set your identity per project if needed: `git config user.email …`.
- **Shared folders (macOS):** By default Docker only shares `/Users`. Add projects outside of it under File Sharing/Mounts in your container runtime's settings. Folders under `Desktop`, `Documents` or iCloud Drive trigger a macOS permission prompt.
- **Updating Claude Code:** `docker build --no-cache -t claude-priv .`

## Troubleshooting

**"credentials could not be saved" / permission errors during builds**
The volumes were created with `root` as owner (e.g. by an older image). Remove them and log in again:

```bash
docker volume rm claude-config cargo-target
```

**Login without stored credentials**
Alternatively, run `claude setup-token` inside the container, write the token to a file only you can read, and pass it to the function:

```bash
echo "CLAUDE_CODE_OAUTH_TOKEN=<token>" > ~/.claude-priv.env
chmod 600 ~/.claude-priv.env
# add to the function:  --env-file ~/.claude-priv.env \
```

Never commit the token file to the repository.

**Reset everything**

```bash
docker volume rm claude-config cargo-target
docker rmi claude-priv
```

## License

MIT, see [LICENSE](LICENSE).
