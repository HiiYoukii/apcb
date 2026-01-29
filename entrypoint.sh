#!/bin/bash

### =======================
#  BASIC PATH SETUP
### =======================

NODE_DIR="/home/container/node"
BUN_DIR="/usr/local/bun"
GO_DIR="/usr/local/go"

export PLAYWRIGHT_BROWSERS_PATH="/usr/local/share/playwright"
export PATH="$NODE_DIR/bin:$BUN_DIR/bin:$GO_DIR/bin:$HOME/.cargo/bin:$PATH"

mkdir -p "$NODE_DIR"

cat > /home/container/.bashrc <<EOF
export PATH="$NODE_DIR/bin:$BUN_DIR/bin:$GO_DIR/bin:\$PATH"
export NODE_PATH="$NODE_DIR/lib/node_modules"
export PLAYWRIGHT_BROWSERS_PATH="$PLAYWRIGHT_BROWSERS_PATH"
EOF

### =======================
#  NODE INSTALLER
### =======================

install_node() {
    [ -z "$NODE_VERSION" ] && return

    CURRENT_VER=$("$NODE_DIR/bin/node" -v 2>/dev/null || echo none)

    TARGET_VER=$(curl -s https://nodejs.org/dist/index.json | jq -r \
        ".[].version | select(startswith(\"v${NODE_VERSION}\"))" | head -n1)

    [ -z "$TARGET_VER" ] && TARGET_VER="v${NODE_VERSION}.0.0"

    if [[ "$CURRENT_VER" != "$TARGET_VER" ]]; then
        echo "Installing Node.js $TARGET_VER..."
        rm -rf "$NODE_DIR"/*
        curl -fsSL "https://nodejs.org/dist/$TARGET_VER/node-$TARGET_VER-linux-x64.tar.gz" \
        | tar -xz --strip-components=1 -C "$NODE_DIR"

        npm install -g npm pm2 pnpm yarn nodemon playwright typescript ts-node --silent
    fi
}

install_node

### =======================
#  CLOUDFLARE TUNNEL
### =======================

if [[ "$ENABLE_CF_TUNNEL" =~ ^(true|1)$ ]] && [ -n "$CF_TOKEN" ]; then
    pkill -f cloudflared 2>/dev/null
    nohup cloudflared tunnel run --token "$CF_TOKEN" \
        > /home/container/.cloudflared.log 2>&1 &
fi

clear

### =======================
#  COLORS
### =======================

C_RESET="\e[0m"
C_CYAN="\e[1;36m"
C_GREEN="\e[1;32m"
C_YELLOW="\e[1;33m"
C_BLUE="\e[1;34m"
C_RED="\e[1;31m"
C_WHITE="\e[1;37m"
C_GRAY="\e[0;37m"

### =======================
#  BANNER
### =======================

echo -e "$C_CYAN"
cat << "EOF"
██╗  ██╗██╗██╗   ██╗ ██████╗ ███████╗██╗  ██╗ ██████╗ ██████╗ 
██║  ██║██║╚██╗ ██╔╝██╔═══██╗██╔════╝██║  ██║██╔═══██╗██╔══██╗
███████║██║ ╚████╔╝ ██║   ██║███████╗███████║██║   ██║██████╔╝
██╔══██║██║  ╚██╔╝  ██║   ██║╚════██║██╔══██║██║   ██║██╔═══╝ 
██║  ██║██║   ██║   ╚██████╔╝███████║██║  ██║╚██████╔╝██║     
╚═╝  ╚═╝╚═╝   ╚═╝    ╚═════╝ ╚══════╝╚═╝  ╚═╝ ╚═════╝ ╚═╝     
EOF
echo -e "$C_RESET"

echo -e "${C_BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RESET}"
echo -e "${C_WHITE}         HIYOSHOP MULTI-RUNTIME TERMINAL${C_RESET}"
echo -e "${C_BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${C_RESET}\n"

### =======================
#  SYSTEM INFO
### =======================

info() { printf "${C_GREEN}%-12s${C_RESET}: ${C_CYAN}%s${C_RESET}\n" "$1" "$2"; }

info "OS" "$(grep PRETTY_NAME /etc/os-release | cut -d= -f2 | tr -d '"')"
info "Kernel" "$(uname -r)"
info "CPU" "$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs)"
info "Uptime" "$(uptime -p | sed 's/up //')"
info "Load" "$(uptime | awk -F'load average:' '{print $2}')"

echo ""

### =======================
#  RUNTIME CHECK
### =======================

runtime() {
    local name=$1 cmd=$2
    local v=$(eval "$cmd" 2>/dev/null || echo "Not Installed")
    [[ "$v" == "Not Installed" ]] \
        && printf "%-12s : ${C_RED}%s${C_RESET}\n" "$name" "$v" \
        || printf "%-12s : ${C_GREEN}%s${C_RESET}\n" "$name" "$v"
}

echo -e "${C_BLUE}▶ INSTALLED RUNTIMES${C_RESET}"
runtime Node "node -v"
runtime Bun "bun -v"
runtime Deno "deno --version | head -n1 | awk '{print \$2}'"
runtime Python "python3 --version | awk '{print \$2}'"
runtime Go "go version | awk '{print \$3}' | sed 's/go//'"

echo ""

echo -e "${C_BLUE}▶ TOOLS${C_RESET}"
runtime PM2 "pm2 -v"
runtime PNPM "pnpm -v"
runtime Yarn "yarn -v"
runtime Git "git --version | awk '{print \$3}'"
runtime Playwright "playwright --version | awk '{print \$2}'"

echo ""
echo -e "${C_YELLOW}Telegram : ${C_CYAN}t.me/hikaruyouki${C_RESET}"
echo -e "${C_YELLOW}TikTok   : ${C_CYAN}tiktok.com/@hikaruyouki${C_RESET}"
echo ""

exec /bin/bash