# what is this ?

A bare bone odoo capable sandbox for running AI agents in a containerized environment.
The container is (should be) isolated from the host network and filesystem,
but can be given access to a project directory and a persistent state volume.
It also has access to internet, so this is not suitable for handling sensitive data.

## build

From this directory, pass the Neovim configuration as a named build context:

```sh
docker build --build-context nvim-config=../editors/neovim -t ai-sandbox .
```

## run

NET_ADMIN is needed only at startup to block LAN/host access; it is dropped
before the shell starts. The host kernel must provide the netfilter REJECT
target used by the firewall.

```sh
docker run -it --rm \
  --cap-add=NET_ADMIN \
  -v /path/to/your/actual/project:/workspace \
  -v ai_agent_state:/state \
  ai-sandbox
```

The image includes the repository's Neovim configuration and plugins, plus the
Lua, Ruff, ty, and Odoo language servers. The Odoo server is used when the
working directory contains an `odools.toml`; its paths must refer to files
inside the container. `odoo_ls_server` and its bundled typeshed match the
version of the Odoo Neovim client pinned in the configuration.
The image sets `AI_SANDBOX=1`, which enables the Neovim Copilot plugin; the
shared configuration does not load it when this variable is unset or different.
For example, the pinned client selects the `main` profile:

```toml
[[config]]
name = "main"
odoo_path = "/workspace/odoo"
addons_paths = ["/workspace/enterprise"]
python_path = "/usr/bin/python3"
```

The default editor configuration and plugins are copied into `/state/home` on
first start. Existing configurations and plugins are not overwritten. To pick
up new image defaults after rebuilding, move the existing
`/state/home/.config/nvim` and `/state/home/.local/share/nvim` aside before
restarting the container.

## Copilot authentication

Both tools can use GitHub's device-code flow: the container displays a code and
polls GitHub after you approve it in a browser on the host. No inbound port or
container access to the host's network is needed. The container cannot launch
a host browser, so its browser helper displays the URL to open instead.

* **Neovim:** start `nvim`, run `:Copilot setup`, and press Enter when prompted.
  Open the displayed URL on the host, enter the displayed code, and authorize
  the app. `:Copilot! setup` uses the manual flow without the Enter prompt.
* **Copilot CLI:** run `copilot login --device-code`. Alternatively, run
  `copilot`, use `/login`, choose your GitHub account type, and select **Sign in
  with a device code**. Open the displayed URL and enter the code. Do not select
  the CLI's browser sign-in option: its localhost callback is not forwarded.

Neovim copies the code using OSC 52 when the host terminal supports it;
otherwise copy the displayed code manually. The CLI may also ask you to copy
the code manually when no system clipboard is available. Authentication is
stored in the persistent state volume; without a system credential store the
CLI stores its token in a plaintext file under `/state/home/.copilot`.
Environment tokens such as `COPILOT_GITHUB_TOKEN` take precedence over a CLI
login.

## Optional published ports

For development servers (not Copilot login), add for example:

```sh
  -e PUBLISH_PORTS="8069 8000" \
  -p 127.0.0.1:8069:8069 \
  -p 127.0.0.1:8000:8000
```

Ports listed in `PUBLISH_PORTS` (space-separated, ranges like `8000:8010` allowed) are forwarded from the
container's network interface to `127.0.0.1` inside it, so services bound to localhost (OAuth login
callbacks, test web servers) are reachable from the host browser. Each port must also be published with `-p`.
Both settings are fixed at `docker run` time; changing them requires starting a new container.
Pass the same port numbers on both sides (host:container) so redirect URLs such as `http://localhost:PORT/...` work.

## Smoke tests

After building the image, run `bash tests/smoke.sh ai-sandbox` from this
directory. If the host lacks the firewall's netfilter support, the editor and
language-server checks can be run with
`AI_SANDBOX_TEST_SKIP_FIREWALL=1 bash tests/smoke.sh ai-sandbox`. This bypasses
network isolation for the test containers and does not test the firewall.

## wipe memory

docker volume rm ai_agent_state
