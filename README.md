<div align="center">
  <img src="assets/logo.svg" alt="Inscrap logo" width="128" />
  <h1>Inscrap</h1>
  <p>Export a product catalog from any <a href="https://www.insales.ru/">InSales</a> store to JSON, CSV, XLSX, or TXT with a single command.</p>

  <p>
    <a href="https://github.com/exec-cmd/insales-scraper/actions/workflows/ci.yml"><img src="https://github.com/exec-cmd/insales-scraper/actions/workflows/ci.yml/badge.svg" alt="CI" /></a>
    <a href="https://www.python.org/"><img src="https://img.shields.io/badge/python-3.13%2B-3776AB?logo=python&logoColor=white" alt="Python 3.13+" /></a>
    <a href="https://github.com/exec-cmd/insales-scraper/releases"><img src="https://img.shields.io/github/v/release/exec-cmd/insales-scraper" alt="Release" /></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="License: MIT" /></a>
  </p>

  <p>
    <strong>English</strong> · <a href="README.RU.md">Русский</a>
    &nbsp;|&nbsp;
    <a href="#install">Install</a> · <a href="#usage">Usage</a> · <a href="https://github.com/exec-cmd/insales-scraper/releases">Releases</a>
  </p>
</div>

## About

Inscrap reads product URLs from an InSales store's `sitemap.xml`, fetches each product through its JSON endpoint, and saves titles, descriptions, prices, stock levels, images, and variants to a file.

- **Multiple export formats.** Save directly to `.json`, `.csv`, `.xlsx`, or `.txt` based on the output file extension.
- **Concurrent scraping with retries.** Tune simultaneous requests (`-c`), retries (`-r`), proxies (`-p`), and fail-fast behavior (`-f`).
- **Pluggable HTTP transports.** Switch between `httpx` (default) and `curl_cffi` via `-t`.
- **Scheduled runs and autostart.** Repeat scrapes on an interval (`--count` / `--interval`) or install a systemd user service on Linux (`inscrap install-service`).

## Screenshots

<p align="center">
  <img src="assets/screenshots/scrape.png" alt="Inscrap scraping progress and summary" width="820" />
</p>

<p align="center">
  <img src="assets/screenshots/cli.png" alt="Inscrap CLI options and HTTP transports" width="820" />
</p>

## Install

### Linux / macOS

```sh
curl -fsSL https://raw.githubusercontent.com/exec-cmd/insales-scraper/main/install.sh | sh
```

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/exec-cmd/insales-scraper/main/install.ps1 | iex
```

The installer checks for [uv](https://docs.astral.sh/uv/) (offering to install it if missing) and installs the latest release wheel as an isolated `uv` tool.

### Other methods

Requires Python 3.13+ and [uv](https://docs.astral.sh/uv/).

- **From a GitHub Release wheel:** download `insales_scraper-<version>-py3-none-any.whl` from [Releases](https://github.com/exec-cmd/insales-scraper/releases) and run:
  ```sh
  uv tool install ./insales_scraper-<version>-py3-none-any.whl
  ```
- **From a cloned repository (global tool):**
  ```sh
  uv tool install .
  inscrap run --help
  ```
- **Build wheel locally:**
  ```sh
  uv build
  uv tool install dist/insales_scraper-1.3.0-py3-none-any.whl
  ```
- **Run without installing (from a cloned repo):**
  ```sh
  uv run inscrap run https://shop.example.com -o products.xlsx
  ```
- **Uninstall:**
  ```sh
  uv tool uninstall insales-scraper
  ```

## Usage

```sh
inscrap run URL [OPTIONS]
inscrap transport                       # list available HTTP transports
inscrap install-service URL [OPTIONS]   # run as a systemd user service (Linux)
inscrap uninstall                       # remove that service
```

You can pass either the store URL or a direct `sitemap.xml` URL. The output format follows the file extension (without `-o`, the result is saved to `output.json`):

```sh
inscrap run https://shop.example.com -o products.json
inscrap run https://shop.example.com -o products.csv
inscrap run https://shop.example.com -o products.xlsx
inscrap run https://shop.example.com -o products.txt
inscrap run https://shop.example.com/sitemap.xml
```

> [!NOTE]
> The output directory must already exist (`mkdir -p data`).

### Options

`run` and `install-service` accept the same options:

| Option | Description | Default |
| --- | --- | --- |
| `-o`, `--output` | Output path. Format is chosen by the `.json`, `.csv`, `.xlsx`, or `.txt` extension. | `output.json` |
| `-c`, `--concurrency` | Maximum simultaneous product requests, 1–50. | `5` |
| `-r`, `--retries` | Maximum request attempts per URL, including the first one, 1–50. | `5` |
| `-t`, `--transport` | HTTP client: `httpx` or `curl_cffi`. See `inscrap transport`. | `httpx` |
| `-f`, `--fail-fast` | Abort the whole run after the first product request fails. | off |
| `-p`, `--proxy` | Proxy URL for HTTP requests. | none |
| `--interval` | Seconds to wait between runs, minimum 1. | `15` |
| `--count` | Number of runs, minimum 1. | `1` |

For large catalogs, raise concurrency gradually to avoid overloading the store:

```sh
inscrap run https://shop.example.com -c 10 -r 3 -o catalog.csv
```

### Scheduled runs and autostart

`--count` runs the scrape several times in a row, waiting `--interval` seconds between runs. **Each run overwrites the output file**, so the file always holds the latest snapshot:

```sh
inscrap run https://shop.example.com -o data/catalog.json --count 24 --interval 3600
```

On Linux with systemd, `install-service` writes a user unit to `~/.config/systemd/user/inscrap.service`, enables it, and starts it right away (`inscrap` must be on `PATH`):

```sh
inscrap install-service https://shop.example.com -o data/catalog.csv --count 24 --interval 3600
inscrap uninstall
```

The unit restarts on failure. Both commands call `systemctl --user`.

### Exported data

Each product includes ID, title, description, URL, availability, images, and variants. Each variant includes ID, title, SKU, barcode, availability, quantity, price, and old price.

| Format | Layout |
| --- | --- |
| JSON | Full nested structure: products with their variants. |
| CSV / XLSX | One row per variant; product fields repeat on each row. Images are joined with `; `. |
| TXT | Text representation of each product. |

### How it works

1. Opens the given `sitemap.xml` (for a store URL, appends `/sitemap.xml`).
2. Keeps links containing `/product/`.
3. Requests each product's JSON by appending `.json` to its URL.
4. Saves the loaded products. Failed products are skipped by default and counted in the final summary; use `--fail-fast` to abort instead.
