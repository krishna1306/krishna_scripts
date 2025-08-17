#!/bin/bash

# Colors for output formatting
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Unicode symbols for status
SUCCESS="✅"
ERROR="❌"
INFO="ℹ️"
ARROW="➡️"
PACKAGE="📦"

# Function to print colored status messages
print_status() {
    local status=$1
    local message=$2
    local color=$3
    echo -e "${color}${status} ${message}${NC}"
}

# Function to print section headers
print_header() {
    local message=$1
    echo -e "\n${CYAN}${'='*60}${NC}"
    echo -e "${CYAN}${message}${NC}"
    echo -e "${CYAN}${'='*60}${NC}\n"
}

# Function to handle errors
handle_error() {
    local command=$1
    local error_message=$2
    print_status "$ERROR" "$error_message" "$RED"
    exit 1
}

# Main script starts here
clear
print_header "📋 PACKAGE INVENTORY UPDATER"
print_status "$INFO" "Starting package inventory update process..." "$BLUE"

# Update brew packages list
print_status "$ARROW" "Collecting Homebrew packages..." "$YELLOW"
if brew list --full-name | cat > ~/brew_tools_my_mac; then
    BREW_COUNT=$(wc -l < ~/brew_tools_my_mac)
    print_status "$SUCCESS" "Homebrew packages saved ($BREW_COUNT packages found)" "$GREEN"
else
    handle_error "brew" "Failed to collect Homebrew packages"
fi

# Update cargo packages list
print_status "$ARROW" "Collecting Cargo packages..." "$YELLOW"
if cargo install --list > ~/cargo-installed-packages.txt 2>/dev/null; then
    CARGO_COUNT=$(grep -c "^[a-zA-Z]" ~/cargo-installed-packages.txt 2>/dev/null || echo "0")
    print_status "$SUCCESS" "Cargo packages saved ($CARGO_COUNT packages found)" "$GREEN"
else
    print_status "$ERROR" "Failed to collect Cargo packages (cargo may not be installed)" "$RED"
    # Create empty file to avoid issues with yadm
    touch ~/cargo-installed-packages.txt
fi

# Update npm packages list
print_status "$ARROW" "Collecting NPM global packages..." "$YELLOW"
if npm list -g --depth=0 --parseable 2>/dev/null | sed '1d' | awk -F/ '{print $NF}' > ~/npm-global-packages.txt; then
    NPM_COUNT=$(wc -l < ~/npm-global-packages.txt)
    print_status "$SUCCESS" "NPM packages saved ($NPM_COUNT packages found)" "$GREEN"
else
    print_status "$ERROR" "Failed to collect NPM packages (npm may not be installed)" "$RED"
    # Create empty file to avoid issues with yadm
    touch ~/npm-global-packages.txt
fi

# Check if there are any changes to commit
print_status "$ARROW" "Checking for changes..." "$YELLOW"
if yadm diff --quiet; then
    print_status "$INFO" "No changes detected - package lists are up to date" "$BLUE"
    exit 0
fi

# Stage and commit changes with yadm
print_status "$ARROW" "Staging and committing changes..." "$YELLOW"
COMMIT_MESSAGE="Update installed packages lists - $(date '+%Y-%m-%d %H:%M:%S')"
if yadm commit -a -m "$COMMIT_MESSAGE"; then
    print_status "$SUCCESS" "Changes committed successfully" "$GREEN"
else
    handle_error "yadm commit" "Failed to commit changes"
fi

# Push changes to the remote repository
print_status "$ARROW" "Pushing changes to remote repository..." "$YELLOW"
if yadm push; then
    print_status "$SUCCESS" "Changes pushed to remote repository" "$GREEN"
else
    handle_error "yadm push" "Failed to push changes to remote repository"
fi

# Final summary
print_header "📊 SUMMARY"
echo -e "${GREEN}$PACKAGE Homebrew packages: $BREW_COUNT${NC}"
echo -e "${GREEN}$PACKAGE Cargo packages: $CARGO_COUNT${NC}"
echo -e "${GREEN}$PACKAGE NPM packages: $NPM_COUNT${NC}"
echo -e "\n${GREEN}${SUCCESS} Package inventory update completed successfully!${NC}\n"
