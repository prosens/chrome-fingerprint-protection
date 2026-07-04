#!/bin/bash
set -e

# Ensure the working directory is set to the folder containing this script
cd "$(dirname "$0")"

# Colors for terminal styling
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

echo -e "${CYAN}${BOLD}====================================================${NC}"
echo -e "${CYAN}${BOLD}     Chrome Touch ID Protector Installer for macOS  ${NC}"
echo -e "${CYAN}${BOLD}====================================================${NC}"

# Define paths
INSTALL_DIR="$HOME/Library/Application Support/ChromeTouchIDProtector"
LAUNCH_AGENT_DIR="$HOME/Library/LaunchAgents"
PLIST_FILE="$LAUNCH_AGENT_DIR/com.user.chrometouchidprotector.plist"

# 1. Create install directory
echo -e "${BLUE}[1/5] Creating installation directory...${NC}"
mkdir -p "$INSTALL_DIR"

# 2. Compile or copy executable
echo -e "${BLUE}[2/5] Deploying executable...${NC}"
SCRIPT_DIR="$(pwd)"

if [ -f "$SCRIPT_DIR/main.swift" ] && command -v swiftc >/dev/null 2>&1; then
    echo -e "${YELLOW}Compiling fresh binary from source code for native architecture...${NC}"
    swiftc -o "$INSTALL_DIR/chrome-touchid-protector" "$SCRIPT_DIR/main.swift"
else
    if [ -f "$SCRIPT_DIR/chrome-touchid-protector" ]; then
        echo -e "Deploying pre-compiled binary...${NC}"
        cp "$SCRIPT_DIR/chrome-touchid-protector" "$INSTALL_DIR/chrome-touchid-protector"
    else
        echo -e "${RED}Error: Neither source code (main.swift) nor pre-compiled binary (chrome-touchid-protector) found!${NC}"
        echo -e "${YELLOW}Please ensure you extracted the entire folder containing all files before running.${NC}"
        read -n 1 -s -r -p "Press any key to exit..."
        exit 1
    fi
fi
chmod +x "$INSTALL_DIR/chrome-touchid-protector"

# 3. Deploy configuration
echo -e "${BLUE}[3/5] Deploying configuration...${NC}"
if [ -f "$INSTALL_DIR/config.json" ]; then
    echo -e "${YELLOW}Configuration file already exists at target location. Keeping existing settings.${NC}"
else
    if [ -f "$SCRIPT_DIR/config.json" ]; then
        cp "$SCRIPT_DIR/config.json" "$INSTALL_DIR/config.json"
    else
        echo -e "Creating default configuration file (20s timeout)..."
        echo '{"timeout_seconds": 20}' > "$INSTALL_DIR/config.json"
    fi
fi

# 4. Generate dynamic LaunchAgent plist
echo -e "${BLUE}[4/5] Setting up macOS LaunchAgent...${NC}"
mkdir -p "$LAUNCH_AGENT_DIR"

# Unload existing agent if running
if launchctl list | grep -q "com.user.chrometouchidprotector"; then
    echo -e "${YELLOW}Stopping existing agent...${NC}"
    launchctl unload "$PLIST_FILE" 2>/dev/null || true
fi

cat <<EOF > "$PLIST_FILE"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.user.chrometouchidprotector</string>
    <key>ProgramArguments</key>
    <array>
        <string>$INSTALL_DIR/chrome-touchid-protector</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>$INSTALL_DIR/stdout.log</string>
    <key>StandardErrorPath</key>
    <string>$INSTALL_DIR/stderr.log</string>
</dict>
</plist>
EOF

# 5. Load the LaunchAgent
echo -e "${BLUE}[5/5] Launching background daemon...${NC}"
launchctl load "$PLIST_FILE"

echo -e "\n${GREEN}${BOLD}✓ Installation Completed Successfully!${NC}"
echo -e "${BLUE}----------------------------------------------------${NC}"
echo -e "The background service is now active and will protect Google Chrome."
echo -e "Files installed:"
echo -e "  - Executable:  ${CYAN}$INSTALL_DIR/chrome-touchid-protector${NC}"
echo -e "  - Config:      ${CYAN}$INSTALL_DIR/config.json${NC}"
echo -e "  - LaunchAgent: ${CYAN}$PLIST_FILE${NC}"
echo -e "${BLUE}----------------------------------------------------${NC}"
echo -e "To change the timeout, edit ${BOLD}$INSTALL_DIR/config.json${NC}."
echo -e "${CYAN}${BOLD}====================================================${NC}"
echo -e "${YELLOW}You can close this Terminal window now.${NC}"
read -n 1 -s -r -p "Press any key to close..."
echo ""
