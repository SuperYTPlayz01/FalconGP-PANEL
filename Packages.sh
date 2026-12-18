
#!/bin/bash

# ═══════════════════════════════════════════════════════════════
# 🦅 FalconGP V2 — ULTIMATE PACKAGES INSTALLER
# Version: 2.1.0
# AnosCloud™ — Powered By FalconGP
# ═══════════════════════════════════════════════════════════════

VERSION="2.1.0"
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
    echo -e "${RED}Please run this installer as root.${RESET}"
    echo "sudo bash FalconGP-Packages.sh"
    exit 1
fi

mkdir -p "$LOG_DIR"
touch "$LOG_FILE"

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

install_package() {
    local package="$1"
    TOTAL=$((TOTAL + 1))

    echo
    echo -e "${CYAN}➜ Installing: $package${RESET}"

    if dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q "install ok installed"; then
        success "$package is already installed."
        SUCCESS+=("$package (already installed)")
        return 0
    fi

    if apt-get install -y "$package" >> "$LOG_FILE" 2>&1; then
        if dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q "install ok installed"; then
            success "$package installed successfully."
            SUCCESS+=("$package")
            return 0
        fi
    fi

    error "Failed to install $package. Skipping..."
    FAILED+=("$package")
    return 0
}

check_command() {
    local cmd="$1"

    if command -v "$cmd" >/dev/null 2>&1; then
        success "$cmd is available."
    else
        warning "$cmd is unavailable."
    fi
}

# ───────────────────────────────────────────────────────────────
# Header
# ───────────────────────────────────────────────────────────────

clear

echo -e "${RED}"
cat <<'EOF'
███████╗ █████╗ ██╗      ██████╗ ███╗   ██╗
██╔════╝██╔══██╗██║     ██╔═══██╗████╗  ██║
█████╗  ███████║██║     ██║   ██║██╔██╗ ██║
██╔══╝  ██╔══██║██║     ██║   ██║██║╚██╗██║
██║     ██║  ██║╚██████╔╝╚██████╔╝██║ ╚████║
╚═╝     ╚═╝  ╚═╝ ╚═════╝  ╚═════╝ ╚═╝  ╚═══╝
EOF
echo -e "${RESET}"

echo -e "${WHITE}       FalconGP V2 — Ultimate Installer${RESET}"
echo -e "${CYAN}                  Version $VERSION${RESET}"
echo -e "${YELLOW}          AnosCloud™ — Powered By FalconGP${RESET}"

echo
echo "Installation log: $LOG_FILE"
echo "Started: $(date)"

echo "FalconGP V2 Installer - $VERSION" >> "$LOG_FILE"

# ───────────────────────────────────────────────────────────────
# 1. APT Update
# ───────────────────────────────────────────────────────────────

header "1. SYSTEM UPDATE"

if apt-get update >> "$LOG_FILE" 2>&1; then
    success "APT update completed."
else
    warning "APT update failed. Continuing with available package lists."
fi

if apt-get upgrade -y >> "$LOG_FILE" 2>&1; then
    success "System upgrade completed."
else
    warning "Some system upgrades failed."
fi

# ───────────────────────────────────────────────────────────────
# 2. Basic Packages
# ───────────────────────────────────────────────────────────────

header "2. BASIC VPS PACKAGES"

BASIC_PACKAGES=(
    curl
    wget
    git
    unzip
    zip
    tar
    nano
    ca-certificates
    gnupg
    software-properties-common
    apt-transport-https
    screen
    rsync
    gzip
    file
    lsof
)

for package in "${BASIC_PACKAGES[@]}"; do
    install_package "$package"
done

# ───────────────────────────────────────────────────────────────
# 3. Node.js 20 + NPM
# ───────────────────────────────────────────────────────────────

header "3. NODE.JS 20 + NPM"

echo "Configuring NodeSource repository..."

if curl -fsSL https://deb.nodesource.com/setup_20.x -o /tmp/falcon-nodesource.sh; then
    if bash /tmp/falcon-nodesource.sh >> "$LOG_FILE" 2>&1; then
        success "NodeSource repository configured."
        install_package nodejs
    else
        warning "NodeSource setup failed."
        FAILED+=("NodeSource repository")
    fi
else
    warning "Unable to download NodeSource setup."
    FAILED+=("NodeSource download")
fi

rm -f /tmp/falcon-nodesource.sh

if command -v node >/dev/null 2>&1; then
    success "Node.js: $(node -v)"
else
    warning "Node.js is unavailable."
fi

if command -v npm >/dev/null 2>&1; then
    success "NPM: $(npm -v)"
else
    warning "NPM is unavailable."
fi

# ───────────────────────────────────────────────────────────────
# 4. Docker
# ───────────────────────────────────────────────────────────────

header "4. DOCKER ENGINE"

read -rp "Are you sure you want to install Docker? (y/n): " DOCKER_CONFIRM

case "$DOCKER_CONFIRM" in
    [yY]|[yY][eE][sS])

        install_package docker.io

        if command -v docker >/dev/null 2>&1; then

            success "Docker CLI: $(docker --version)"

            if [ "$(ps -p 1 -o comm= 2>/dev/null | tr -d ' ')" = "systemd" ]; then

                echo "Starting Docker service..."

                if systemctl enable docker >> "$LOG_FILE" 2>&1 &&
                   systemctl start docker >> "$LOG_FILE" 2>&1; then

                    success "Docker service started."

                else
                    warning "Docker service failed to start."
                fi

            else
                warning "systemd is unavailable. Docker daemon was not started."
            fi

            if docker info >/dev/null 2>&1; then
                success "Docker daemon is working."
            else
                warning "Docker CLI exists, but Docker daemon is unavailable."
            fi

        else
            FAILED+=("Docker CLI verification")
        fi
        ;;

    [nN]|[nN][oO])
        SKIPPED+=("Docker installation (user declined)")
        echo -e "${YELLOW}Docker installation skipped.${RESET}"
        ;;

    *)
        SKIPPED+=("Docker installation (invalid confirmation)")
        warning "Invalid choice. Docker skipped."
        ;;
esac

# ───────────────────────────────────────────────────────────────
# 5. Java Runtimes
# ───────────────────────────────────────────────────────────────

header "5. MINECRAFT JAVA RUNTIMES"

JAVA_PACKAGES=(
    openjdk-8-jre-headless
    openjdk-17-jre-headless
    openjdk-21-jre-headless
    openjdk-25-jre-headless
)

for package in "${JAVA_PACKAGES[@]}"; do
    install_package "$package"
done

echo
echo "Available Java installations:"

if command -v update-alternatives >/dev/null 2>&1; then
    update-alternatives --list java 2>/dev/null || true
fi

echo

if command -v java >/dev/null 2>&1; then
    java -version 2>&1
else
    warning "No Java runtime is available."
fi

# ───────────────────────────────────────────────────────────────
# 6. Networking Packages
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
# 7. File & Archive Tools
# ───────────────────────────────────────────────────────────────

header "7. FILE & ARCHIVE TOOLS"

FILE_PACKAGES=(
    file
    rsync
    gzip
    tar
    zip
    unzip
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
    echo
    ufw status || true
    warning "UFW was not enabled automatically. Configure SSH and required ports first."
fi

# ───────────────────────────────────────────────────────────────
# 9. PM2
# ───────────────────────────────────────────────────────────────

header "9. PM2 PROCESS MANAGER"

if command -v npm >/dev/null 2>&1; then

    echo "Installing PM2..."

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

else
    warning "NPM unavailable. PM2 installation skipped."
    SKIPPED+=("PM2 (NPM unavailable)")
fi

# ───────────────────────────────────────────────────────────────
# 10. Bedrock Runtime
# ───────────────────────────────────────────────────────────────

header "10. BEDROCK RUNTIME"

echo "Native Bedrock servers do not require Java."
echo "FalconGP can use its legacy local runtime for Bedrock,"
echo "proxy servers and other unsupported software."

# ───────────────────────────────────────────────────────────────
# 11. AI Configuration
# ───────────────────────────────────────────────────────────────

header "11. AI CONFIGURATION"

echo "FalconGP V2 includes AI-powered features."
echo "Configure AI providers/API keys through FalconGP."
echo
warning "AI providers and API keys must be configured separately."

# ───────────────────────────────────────────────────────────────
# 12. Final Verification
# ───────────────────────────────────────────────────────────────

header "12. FINAL SYSTEM VERIFICATION"

echo
echo "Node.js:"
check_command node
node -v 2>/dev/null || true

echo
echo "NPM:"
check_command npm
npm -v 2>/dev/null || true

echo
echo "Docker:"
check_command docker
docker --version 2>/dev/null || true

echo
echo "PM2:"
check_command pm2
pm2 -v 2>/dev/null || true

echo
echo "Java:"
check_command java
java -version 2>&1 || true

echo
echo "Git:"
check_command git
git --version 2>/dev/null || true

echo
echo "cURL:"
check_command curl

echo
echo "Wget:"
check_command wget

# ───────────────────────────────────────────────────────────────
# 13. Final Report
# ───────────────────────────────────────────────────────────────

header "FALCONGP V2 — INSTALLATION REPORT"

echo
echo -e "${WHITE}Version:${RESET} $VERSION"
echo -e "${WHITE}Finished:${RESET} $(date)"
echo -e "${WHITE}Total package attempts:${RESET} $TOTAL"

echo
echo -e "${GREEN}━━━━━━━━━━━━ SUCCESSFUL ━━━━━━━━━━━━${RESET}"

if [ "${#SUCCESS[@]}" -gt 0 ]; then
    for item in "${SUCCESS[@]}"; do
        echo -e "${GREEN}✔ $item${RESET}"
    done
else
    echo "None"
fi

echo
echo -e "${RED}━━━━━━━━━━━━ FAILED ━━━━━━━━━━━━${RESET}"

if [ "${#FAILED[@]}" -gt 0 ]; then
    for item in "${FAILED[@]}"; do
        echo -e "${RED}✖ $item${RESET}"
    done
else
    success "No recorded installation failures."
fi

echo
echo -e "${YELLOW}━━━━━━━━━━━━ SKIPPED ━━━━━━━━━━━━${RESET}"

if [ "${#SKIPPED[@]}" -gt 0 ]; then
    for item in "${SKIPPED[@]}"; do
        echo -e "${YELLOW}➜ $item${RESET}"
    done
else
    echo "None"
fi

echo
echo -e "${CYAN}━━━━━━━━━━━━ WARNINGS ━━━━━━━━━━━━${RESET}"

if [ "${#WARNINGS[@]}" -gt 0 ]; then
    for item in "${WARNINGS[@]}"; do
        echo -e "${YELLOW}⚠ $item${RESET}"
    done
else
    echo "None"
fi

echo
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

if [ "${#FAILED[@]}" -eq 0 ]; then
    echo -e "${GREEN}✔ FalconGP V2 installation completed!${RESET}"
else
    echo -e "${YELLOW}⚠ Installation completed with some failures.${RESET}"
fi

echo
echo -e "${WHITE}Full installation log:${RESET}"
echo "$LOG_FILE"

echo
echo -e "${WHITE}🦅 FalconGP V2 — Built Bigger. Built Smarter.${RESET}"
echo -e "${CYAN}AnosCloud™ — Powered By FalconGP${RESET}"

echo
