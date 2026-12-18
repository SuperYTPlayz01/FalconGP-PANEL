#!/bin/bash

# ═══════════════════════════════════════════════════════════════
# 🦅 FalconGP V2 — ULTIMATE PACKAGES INSTALLER
# Version: 2.2.0
# AnosCloud™ — Powered By FalconGP
# ═══════════════════════════════════════════════════════════════

VERSION="2.2.0"
LOG_DIR="/var/log/falcon-gp"
LOG_FILE="$LOG_DIR/installer.log"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BLUE='\033[0;34m'
WHITE='\033[1;37m'
RESET='\033[0m'

SUCCESS=()
FAILED=()
SKIPPED=()
WARNINGS=()

TOTAL=0

# ───────────────────────────────────────────────────────────────
# Root Check
# ───────────────────────────────────────────────────────────────

if [ "$EUID" -ne 0 ]; then
    echo "Please run this installer as root."
    exit 1
fi

mkdir -p "$LOG_DIR" 2>/dev/null
touch "$LOG_FILE" 2>/dev/null

# ───────────────────────────────────────────────────────────────
# Helper Functions
# ───────────────────────────────────────────────────────────────

header() {
    echo
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${WHITE}$1${RESET}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
}

success() {
    echo -e "${GREEN}✔ $1${RESET}"
}

warning() {
    echo -e "${YELLOW}⚠ $1${RESET}"
    WARNINGS+=("$1")
}

error() {
    echo -e "${RED}✖ $1${RESET}"
}

run_task() {
    local name="$1"
    shift

    TOTAL=$((TOTAL + 1))

    echo
    echo -e "${CYAN}➜ $name${RESET}"

    if "$@" >> "$LOG_FILE" 2>&1; then
        success "$name"
        SUCCESS+=("$name")
    else
        error "$name failed."
        FAILED+=("$name")
    fi

    return 0
}

install_package() {
    local package="$1"

    TOTAL=$((TOTAL + 1))

    echo
    echo -e "${CYAN}➜ Installing $package...${RESET}"

    if dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q "install ok installed"; then
        success "$package already installed."
        SUCCESS+=("$package (already installed)")
        return 0
    fi

    if ! apt-cache show "$package" >/dev/null 2>&1; then
        warning "$package unavailable in repositories."
        SKIPPED+=("$package (unavailable)")
        return 0
    fi

    if apt-get install -y "$package" >> "$LOG_FILE" 2>&1; then
        if dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q "install ok installed"; then
            success "$package installed."
            SUCCESS+=("$package")
        else
            error "$package installation could not be verified."
            FAILED+=("$package (verification failed)")
        fi
    else
        error "$package installation failed."
        FAILED+=("$package")
    fi

    return 0
}

check_command() {
    local command_name="$1"

    if command -v "$command_name" >/dev/null 2>&1; then
        success "$command_name is available."
    else
        warning "$command_name is unavailable."
    fi
}

# ───────────────────────────────────────────────────────────────
# Header
# ───────────────────────────────────────────────────────────────

clear 2>/dev/null || true

echo -e "${RED}"
cat <<'EOF'
███████╗ █████╗ ██╗      ██████╗ ███╗   ██╗
██╔════╝██╔══██╗██║     ██╔═══██╗████╗  ██║
█████╗  ███████║██║     ██║   ██║██╔██╗ ██║
██╔══╝  ██╔══██║██║     ██║   ██║██║╚██╗██║
██║     ██║  ██║╚██████╔╝╚██████╔╝██║ ╚████║
╚═╝     ╚═╝  ╚═════╝  ╚═════╝ ╚═╝  ╚═══╝
EOF
echo -e "${RESET}"

echo -e "${WHITE}       FalconGP V2 — Ultimate Installer${RESET}"
echo -e "${CYAN}                  Version $VERSION${RESET}"
echo -e "${YELLOW}          AnosCloud™ — Powered By FalconGP${RESET}"

echo
echo "Log: $LOG_FILE"
echo "Started: $(date)"

# ───────────────────────────────────────────────────────────────
# 1. APT UPDATE
# ───────────────────────────────────────────────────────────────

header "1. SYSTEM UPDATE"

if apt-get update >> "$LOG_FILE" 2>&1; then
    success "APT update completed."
else
    warning "APT update failed. Continuing with cached package lists."
fi

if apt-get upgrade -y >> "$LOG_FILE" 2>&1; then
    success "APT upgrade completed."
else
    warning "Some system upgrades failed."
fi

# ───────────────────────────────────────────────────────────────
# 2. BASIC PACKAGES
# ───────────────────────────────────────────────────────────────

header "2. BASIC VPS PACKAGES"

BASIC_PACKAGES=(
    curl wget git unzip zip tar nano
    ca-certificates gnupg
    software-properties-common
    apt-transport-https
    screen rsync gzip file lsof
)

for package in "${BASIC_PACKAGES[@]}"; do
    install_package "$package"
done

# ───────────────────────────────────────────────────────────────
# 3. NODE.JS 20 + NPM
# ───────────────────────────────────────────────────────────────

header "3. NODE.JS 20 + NPM"

if command -v node >/dev/null 2>&1; then
    NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null)"

    if [ "$NODE_MAJOR" = "20" ]; then
        success "Node.js 20 already installed."
    else
        warning "Existing Node.js version: $(node -v)"
    fi
fi

if ! command -v node >/dev/null 2>&1; then

    if curl -fsSL https://deb.nodesource.com/setup_20.x \
        -o /tmp/falcon-nodesource.sh; then

        if bash /tmp/falcon-nodesource.sh >> "$LOG_FILE" 2>&1; then
            install_package nodejs
        else
            FAILED+=("NodeSource setup")
            error "NodeSource setup failed."
        fi

    else
        FAILED+=("NodeSource download")
        error "NodeSource download failed."
    fi

    rm -f /tmp/falcon-nodesource.sh

fi

if command -v node >/dev/null 2>&1; then
    success "Node.js: $(node -v)"
else
    warning "Node.js unavailable."
fi

if command -v npm >/dev/null 2>&1; then
    success "NPM: $(npm -v)"
else
    warning "NPM unavailable."
fi

# ───────────────────────────────────────────────────────────────
# 4. DOCKER
# ───────────────────────────────────────────────────────────────

header "4. DOCKER ENGINE"

read -rp "Are you sure you want to install Docker? (y/n): " DOCKER_CONFIRM

case "$DOCKER_CONFIRM" in

    [yY]|[yY][eE][sS])

        install_package docker.io

        if command -v docker >/dev/null 2>&1; then

            success "Docker CLI: $(docker --version)"

            if [ "$(ps -p 1 -o comm= 2>/dev/null | tr -d ' ')" = "systemd" ]; then

                if systemctl enable docker >> "$LOG_FILE" 2>&1 &&
                   systemctl start docker >> "$LOG_FILE" 2>&1; then
                    success "Docker service start requested."
                else
                    warning "Docker service failed to start."
                fi

            else
                warning "systemd unavailable. Docker daemon not started."
            fi

            if docker info >/dev/null 2>&1; then
                success "Docker daemon is working."
                SUCCESS+=("Docker daemon")
            else
                warning "Docker CLI installed, but daemon is unavailable."
                FAILED+=("Docker daemon")
            fi

        else
            FAILED+=("Docker CLI")
        fi

        ;;

    [nN]|[nN][oO])

        SKIPPED+=("Docker (user declined)")
        echo "Docker installation skipped."

        ;;

    *)

        SKIPPED+=("Docker (invalid choice)")
        warning "Invalid choice. Docker skipped."

        ;;

esac

# ───────────────────────────────────────────────────────────────
# 5. JAVA RUNTIMES
# ───────────────────────────────────────────────────────────────

header "5. MINECRAFT JAVA RUNTIMES"

install_java() {
    local version="$1"
    local package="$2"

    echo
    echo -e "${CYAN}➜ Installing Java $version...${RESET}"

    TOTAL=$((TOTAL + 1))

    if dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q "install ok installed"; then
        success "Java $version already installed."
        SUCCESS+=("Java $version (already installed)")
        return 0
    fi

    if ! apt-cache show "$package" >/dev/null 2>&1; then
        warning "Java $version unavailable."
        SKIPPED+=("Java $version (no installation candidate)")
        return 0
    fi

    if apt-get install -y "$package" >> "$LOG_FILE" 2>&1; then
        success "Java $version installed."
        SUCCESS+=("Java $version")
    else
        error "Java $version installation failed."
        FAILED+=("Java $version")
    fi

    return 0
}

install_java 8 openjdk-8-jre-headless
install_java 17 openjdk-17-jre-headless
install_java 21 openjdk-21-jre-headless
install_java 25 openjdk-25-jre-headless

echo
echo "Available Java installations:"
update-alternatives --list java 2>/dev/null || true

if command -v java >/dev/null 2>&1; then
    java -version 2>&1
else
    warning "No Java runtime available."
fi

# ───────────────────────────────────────────────────────────────
# 6. NETWORKING PACKAGES
# ───────────────────────────────────────────────────────────────

header "6. NETWORKING PACKAGES"

NETWORK_PACKAGES=(
    iproute2
    iputils-ping
    dnsutils
    net-tools
    lsof
)

for package in "${NETWORK_PACKAGES[@]}"; do
    install_package "$package"
done

# ───────────────────────────────────────────────────────────────
# 7. FILE TOOLS
# ───────────────────────────────────────────────────────────────

header "7. FILE & ARCHIVE TOOLS"

FILE_PACKAGES=(
    file rsync gzip tar zip unzip
)

for package in "${FILE_PACKAGES[@]}"; do
    install_package "$package"
done

# ───────────────────────────────────────────────────────────────
# 8. UFW
# ───────────────────────────────────────────────────────────────

header "8. UFW FIREWALL"

install_package ufw

if command -v ufw >/dev/null 2>&1; then
    ufw status || true
    warning "UFW not enabled automatically."
fi

# ───────────────────────────────────────────────────────────────
# 9. PM2
# ───────────────────────────────────────────────────────────────

header "9. PM2 PROCESS MANAGER"

if command -v npm >/dev/null 2>&1; then

    if command -v pm2 >/dev/null 2>&1; then
        success "PM2 already installed: $(pm2 -v)"
        SUCCESS+=("PM2 (already installed)")
    else

        if npm install -g pm2 >> "$LOG_FILE" 2>&1; then

            if command -v pm2 >/dev/null 2>&1; then
                success "PM2 installed: $(pm2 -v)"
                SUCCESS+=("PM2")
            else
                FAILED+=("PM2 verification")
            fi

        else
            error "PM2 installation failed."
            FAILED+=("PM2")
        fi

    fi

else
    warning "NPM unavailable. PM2 skipped."
    SKIPPED+=("PM2 (NPM unavailable)")
fi

# ───────────────────────────────────────────────────────────────
# 10. BEDROCK INFORMATION
# ───────────────────────────────────────────────────────────────

header "10. BEDROCK RUNTIME"

echo "Native Bedrock servers do not require Java."
echo "FalconGP can use its legacy local runtime for Bedrock,"
echo "proxy servers and unsupported software."

# ───────────────────────────────────────────────────────────────
# 11. AI CONFIGURATION
# ───────────────────────────────────────────────────────────────

header "11. AI CONFIGURATION"

echo "FalconGP V2 includes AI-powered features."
echo "Configure AI providers and API keys through FalconGP."
warning "AI provider configuration is pending."

# ───────────────────────────────────────────────────────────────
# 12. FINAL VERIFICATION
# ───────────────────────────────────────────────────────────────

header "12. FINAL SYSTEM CHECK"

echo
check_command node
node -v 2>/dev/null || true

echo
check_command npm
npm -v 2>/dev/null || true

echo
check_command pm2
pm2 -v 2>/dev/null || true

echo
check_command docker
docker --version 2>/dev/null || true

echo
check_command java
java -version 2>&1 || true

echo
check_command git
git --version 2>/dev/null || true

echo
check_command curl

echo
check_command wget

# ───────────────────────────────────────────────────────────────
# 13. FINAL REPORT
# ───────────────────────────────────────────────────────────────

header "FALCONGP V2 — INSTALLATION REPORT"

echo
echo -e "${WHITE}Version:${RESET} $VERSION"
echo -e "${WHITE}Total installation attempts:${RESET} $TOTAL"

echo
echo -e "${GREEN}SUCCESSFUL (${#SUCCESS[@]})${RESET}"

for item in "${SUCCESS[@]}"; do
    echo -e "${GREEN}✔ $item${RESET}"
done

echo
echo -e "${RED}FAILED (${#FAILED[@]})${RESET}"

if [ "${#FAILED[@]}" -eq 0 ]; then
    echo "None"
else
    for item in "${FAILED[@]}"; do
        echo -e "${RED}✖ $item${RESET}"
    done
fi

echo
echo -e "${YELLOW}SKIPPED (${#SKIPPED[@]})${RESET}"

if [ "${#SKIPPED[@]}" -eq 0 ]; then
    echo "None"
else
    for item in "${SKIPPED[@]}"; do
        echo -e "${YELLOW}➜ $item${RESET}"
    done
fi

echo
echo -e "${CYAN}WARNINGS (${#WARNINGS[@]})${RESET}"

if [ "${#WARNINGS[@]}" -eq 0 ]; then
    echo "None"
else
    for item in "${WARNINGS[@]}"; do
        echo -e "${YELLOW}⚠ $item${RESET}"
    done
fi

echo
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

if [ "${#FAILED[@]}" -eq 0 ]; then
    echo -e "${GREEN}✔ INSTALLATION COMPLETED${RESET}"
else
    echo -e "${YELLOW}⚠ INSTALLATION COMPLETED WITH FAILURES${RESET}"
fi

echo
echo "Full log: $LOG_FILE"

echo
echo -e "${WHITE}🦅 FalconGP V2 — Built Bigger. Built Smarter.${RESET}"
echo -e "${CYAN}AnosCloud™ — Powered By FalconGP${RESET}"

echo
