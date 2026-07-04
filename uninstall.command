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

echo -e "${RED}${BOLD}====================================================${NC}"
echo -e "${RED}${BOLD}    Chrome Touch ID Protector Uninstaller for macOS  ${NC}"
echo -e "${RED}${BOLD}====================================================${NC}"

# Define paths
INSTALL_DIR="$HOME/Library/Application Support/ChromeTouchIDProtector"
PLIST_FILE="$HOME/Library/LaunchAgents/com.user.chrometouchidprotector.plist"

# 1. Unload the LaunchAgent
echo -e "${BLUE}[1/3] Unloading background daemon...${NC}"
launchctl unload "$PLIST_FILE" 2>/dev/null || true

# 2. Remove the LaunchAgent plist file
echo -e "${BLUE}[2/3] Deleting LaunchAgent plist...${NC}"
rm -f "$PLIST_FILE"

# 3. Delete the install directory
echo -e "${BLUE}[3/3] Deleting installed files and logs...${NC}"
if [ -d "$INSTALL_DIR" ]; then
    rm -rf "$INSTALL_DIR"
fi

echo -e "\n${GREEN}${BOLD}✓ Uninstallation Completed Successfully!${NC}"
echo -e "${BLUE}----------------------------------------------------${NC}"
echo -e "All files, background daemons, configurations, and logs"
echo -e "associated with Chrome Touch ID Protector have been removed."
echo -e "${BLUE}----------------------------------------------------${NC}"
echo -e "${RED}${BOLD}====================================================${NC}"
echo -e "${YELLOW}You can close this Terminal window now.${NC}"
read -n 1 -s -r -p "Press any key to close..."
echo ""
