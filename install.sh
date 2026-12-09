#!/bin/bash
set -e

echo -e "\e[35m  ╱|、       meow.\e[0m"
echo -e "\e[35m(˚ˎ 。7     /\e[0m"
echo -e "\e[35m |、˜〵          \e[0m"
echo -e "\e[35m じしˍ,)ノ\e[0m"
echo ""
echo -e "\e[36m Universal SCRCPY Manager\e[0m"
echo ""

install_scrcpy() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        echo -e "\e[33m [*] Installing scrcpy via Homebrew...\e[0m"
        brew install scrcpy
    elif command -v apt-get >/dev/null 2>&1; then
        echo -e "\e[33m [*] Installing scrcpy via APT...\e[0m"
        sudo apt-get update && sudo apt-get install -y scrcpy
    elif command -v dnf >/dev/null 2>&1; then
        echo -e "\e[33m [*] Installing scrcpy via DNF...\e[0m"
        sudo dnf install -y scrcpy
    elif command -v pacman >/dev/null 2>&1; then
        echo -e "\e[33m [*] Installing scrcpy via Pacman...\e[0m"
        sudo pacman -Sy --noconfirm scrcpy
    elif command -v zypper >/dev/null 2>&1; then
        echo -e "\e[33m [*] Installing scrcpy via Zypper...\e[0m"
        sudo zypper install -y scrcpy
    else
        echo -e "\e[31m [x] No supported package manager found (apt, dnf, pacman, zypper).\e[0m"
        exit 1
    fi
    echo -e "\e[32m [v] Successfully installed SCRCPY!\e[0m"
}

uninstall_scrcpy() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        echo -e "\e[33m [*] Uninstalling scrcpy via Homebrew...\e[0m"
        brew uninstall scrcpy
    elif command -v apt-get >/dev/null 2>&1; then
        echo -e "\e[33m [*] Uninstalling scrcpy via APT...\e[0m"
        sudo apt-get remove -y scrcpy
    elif command -v dnf >/dev/null 2>&1; then
        echo -e "\e[33m [*] Uninstalling scrcpy via DNF...\e[0m"
        sudo dnf remove -y scrcpy
    elif command -v pacman >/dev/null 2>&1; then
        echo -e "\e[33m [*] Uninstalling scrcpy via Pacman...\e[0m"
        sudo pacman -R --noconfirm scrcpy
    elif command -v zypper >/dev/null 2>&1; then
        echo -e "\e[33m [*] Uninstalling scrcpy via Zypper...\e[0m"
        sudo zypper remove -y scrcpy
    else
        echo -e "\e[31m [x] No supported package manager found (apt, dnf, pacman, zypper).\e[0m"
        exit 1
    fi
    echo -e "\e[32m [v] Successfully uninstalled SCRCPY!\e[0m"
}

echo -e "\e[37m 1. Install SCRCPY\e[0m"
echo -e "\e[37m 2. Uninstall SCRCPY\e[0m"
echo ""
read -p " Select an option (1/2): " choice

echo ""
if [ "$choice" == "1" ]; then
    install_scrcpy
elif [ "$choice" == "2" ]; then
    uninstall_scrcpy
else
    echo -e "\e[31m [x] Invalid option selected.\e[0m"
fi
