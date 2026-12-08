# e440web: build, preview and deploy workflow

The site is a MyST (`book-theme`) static HTML build. In production nginx serves
it at `https://dashboard.eoas.ubc.ca/e440/`. Traefik strips the `/e440` prefix
before requests reach nginx.

## Layout

| Path | Purpose |
| --- | --- |
| `myst.yml` | MyST project and site config; the table of contents points to `pages/index.md` |
| `pages/index.md` | Home page, including the data download links |
| `static/data/` | Downloadable data files (e.g. `ammonium_sulphate.json`), kept **outside** MyST's view |
| `doit.sh` | Builds the site with `BASE_URL=/e440` and copies `static/data` into the build |
| `sync.sh` | Copies `_build/html/` to the server's `site/` folder with rsync |
| `nginx.conf` | nginx config for the container (local test and production) |
| `docker-compose.yaml` | Production container (nginx + Traefik labels) |

## Data download links

MyST rewrites every link to a file it can find in the project, including
`{download}` roles, Markdown links and raw `<a href>`, into a hashed copy such
as `_public/ammonium_sulphate-0794…json`. To get a stable URL:

1. Keep data files in `static/data/`, not under `pages/`.
2. Link to them with a plain relative path in `pages/index.md`:
   ```markdown
   - [ammonium_sulphate.json](data/ammonium_sulphate.json)
   ```
   With `BASE_URL=/e440` the theme renders this as
   `href="/e440/data/ammonium_sulphate.json"`.
3. `doit.sh` copies `static/data/` into `_build/html/data/` after the build.

`nginx.conf` sends `Content-Disposition: attachment; filename="<name>"` for
everything under `/data/`. Because of this, "Save link as" (and a plain click)
saves the file with its real name and `.json` extension.

To add a data file, put it in `static/data/`, add a link in `pages/index.md`
and rebuild.

## Build

```bash
pixi shell        # or prefix commands with `pixi run`
./doit.sh
```

`doit.sh` runs:

```bash
BASE_URL=/e440 myst build --html
cp -r static/data _build/html
```

Every URL in the build starts with `/e440/`, so the build has to be served
under `/e440`, both locally and remotely.

## Local preview

### Option A: Python http.server (quick look)

The build expects to live at `/e440/`, so `preview.sh` serves it from a
folder whose `e440` entry points at `_build/html`:

```bash
./preview.sh          # port 8000; or ./preview.sh 8001
```

Open **http://localhost:8000/e440/** (keep the trailing slash). The link
follows rebuilds, so reload the page after each `./doit.sh`.

If you serve `_build/html` at the root of `localhost:8000`, the page fails with
a base URL error. That isn't a build problem: every `/e440/...` path 404s.

`http.server` can't send the `Content-Disposition` header, so Chrome may
suggest a name without `.json` when you use "Save link as". macOS can also hide
the extension in the save dialog.

### Option B: nginx in Docker (checks the download header)

`nginx.conf` expects the prefix to have been stripped already (in production,
Traefik does this). This command runs it at the root of port 8081:

```bash
docker run --rm -d --name e440test -p 8081:80 \
  -v "$PWD/_build/html:/usr/share/nginx/html:ro" \
  -v "$PWD/nginx.conf:/etc/nginx/conf.d/default.conf:ro" \
  nginx:alpine
curl -sI http://localhost:8081/data/ammonium_sulphate.json   # expect Content-Disposition
docker rm -f e440test
```

This is for checking headers with `curl`. Pages browsed here still request
`/e440/...` paths, which this container doesn't strip.

`docker-compose.local.yaml` doesn't mount `nginx.conf`, so it uses nginx's
default config and won't send the download header.

## Remote (production) deploy

1. Build locally: `./doit.sh`
2. Push the built site to the server:
   ```bash
   ./sync.sh     # rsync -avz --delete _build/html/ dashjov:/home/jovyan/repos/e440web/site/
   ```
3. If `nginx.conf` or `docker-compose.yaml` changed, get them onto the server
   (e.g. `git pull` in `/home/jovyan/repos/e440web`), then restart the
   container so nginx rereads its config:
   ```bash
   ssh dashjov 'cd /home/jovyan/repos/e440web && docker compose restart e440web'
   ```
   Changes to site content alone (step 2) don't need a restart.
4. Check:
   ```bash
   curl -sI https://dashboard.eoas.ubc.ca/e440/data/ammonium_sulphate.json
   ```
   Expect `200` and `Content-Disposition: attachment; filename="ammonium_sulphate.json"`.
   Open https://dashboard.eoas.ubc.ca/e440/ and try "Save link as" on the link.

## Gotchas

- **Always build with `BASE_URL=/e440`** (use `doit.sh`). Without it, links
  like `/data/...` miss the `/e440` prefix in production and 404.
- **Don't put download files under `pages/`.** MyST will hash-rename them.
- **Visiting `/e440` without the trailing slash** can break relative links.
  Use `/e440/`.
- Known theme bug: pressing Enter on a search result drops the `BASE_URL`
  prefix (clicking works). See `search_enter_baseurl_issue.md`.
- Claude Code sandbox: `myst build --html` needs to open a local port. In
  `.claude/settings.json`, set `sandbox.network.allowLocalBinding: true`.
