#!/bin/sh
set -eu

REPO="exec-cmd/insales-scraper"
PKG_NAME="insales-scraper"
BIN_NAME="inscrap"
GIT_URL="git+https://github.com/${REPO}.git"
API_URL="https://api.github.com/repos/${REPO}/releases/latest"

say() {
    printf '%s\n' "$*"
}

err() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

prompt() {
    _prompt_msg="$1"
    _default="$2"
    if [ -r /dev/tty ]; then
        printf '%s' "$_prompt_msg" > /dev/tty
        IFS= read -r _reply < /dev/tty || _reply=""
        if [ -z "$_reply" ]; then
            printf '%s' "$_default"
        else
            printf '%s' "$_reply"
        fi
    else
        printf '%s' "$_default"
    fi
}

find_uv() {
    if command -v uv >/dev/null 2>&1; then
        command -v uv
        return 0
    fi
    for _dir in "$HOME/.local/bin" "$HOME/.cargo/bin"; do
        if [ -x "$_dir/uv" ]; then
            printf '%s' "$_dir/uv"
            return 0
        fi
    done
    return 1
}

fetch_latest_wheel_url() {
    if command -v curl >/dev/null 2>&1; then
        _json=$(curl -fsSL "$API_URL" 2>/dev/null || true)
    elif command -v wget >/dev/null 2>&1; then
        _json=$(wget -qO- "$API_URL" 2>/dev/null || true)
    else
        _json=""
    fi
    if [ -z "$_json" ]; then
        return 1
    fi
    _url=$(printf '%s\n' "$_json" \
        | grep '"browser_download_url"' \
        | grep '\.whl"' \
        | head -n 1 \
        | sed -E 's/.*"browser_download_url"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')
    if [ -n "$_url" ]; then
        printf '%s' "$_url"
        return 0
    fi
    return 1
}

say "=== Installing ${PKG_NAME} (${BIN_NAME}) ==="

UV_BIN=$(find_uv || true)
if [ -z "$UV_BIN" ]; then
    say "uv is required to install ${PKG_NAME} as an isolated CLI tool."
    _install_uv=$(prompt "Install uv now from https://astral.sh/uv/install.sh? [Y/n]: " "y")
    case "$_install_uv" in
        [Yy]|[Yy][Ee][Ss])
            if command -v curl >/dev/null 2>&1; then
                curl -LsSf https://astral.sh/uv/install.sh | sh
            elif command -v wget >/dev/null 2>&1; then
                wget -qO- https://astral.sh/uv/install.sh | sh
            else
                err "curl or wget is required to install uv."
            fi
            UV_BIN=$(find_uv || true)
            if [ -z "$UV_BIN" ]; then
                err "uv was installed, but could not be found in PATH or ~/.local/bin."
            fi
            ;;
        *)
            err "Aborted. Install uv first (https://docs.astral.sh/uv/) and re-run this script."
            ;;
    esac
fi

say ""
say "Choose installation source:"
say "  1) Latest release wheel from GitHub Releases (recommended)"
say "  2) Latest main branch from GitHub"
_choice=$(prompt "Selection [1]: " "1")

TARGET=""
case "$_choice" in
    1)
        say "Checking latest release for ${REPO}..."
        TARGET=$(fetch_latest_wheel_url || true)
        if [ -z "$TARGET" ]; then
            say "No wheel found in latest release; falling back to ${GIT_URL}"
            TARGET="$GIT_URL"
        fi
        ;;
    2)
        TARGET="$GIT_URL"
        ;;
    *)
        err "Invalid selection: ${_choice}"
        ;;
esac

say "Installing via: ${UV_BIN} tool install --force ${TARGET}"
"$UV_BIN" tool install --force "$TARGET"

TOOL_BIN_DIR=$("$UV_BIN" tool dir --bin 2>/dev/null || printf '%s' "$HOME/.local/bin")

say ""
say "Done! ${BIN_NAME} has been installed."
case ":$PATH:" in
    *":${TOOL_BIN_DIR}:"*)
        ;;
    *)
        if ! command -v "$BIN_NAME" >/dev/null 2>&1; then
            say ""
            say "Note: ${TOOL_BIN_DIR} is not in your PATH."
            say "Run: uv tool update-shell"
            say "Or add this line to your shell profile (~/.bashrc, ~/.zshrc, etc.):"
            say "  export PATH=\"${TOOL_BIN_DIR}:\$PATH\""
        fi
        ;;
esac

say ""
say "Next steps:"
say "  ${BIN_NAME} --help"
say "  ${BIN_NAME} run https://shop.example.com -o products.xlsx"
