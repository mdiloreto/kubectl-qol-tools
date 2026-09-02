#!/usr/bin/env bash
set -euo pipefail

# Detect shell config
if [[ -n "${ZSH_VERSION-}" || "${SHELL-}" =~ zsh ]]; then
  SHELL_RC="${HOME}/.zshrc"
else
  SHELL_RC="${HOME}/.bashrc"
fi

add_line_once () {
  local line="$1" file="$2"
  grep -Fq "$line" "$file" 2>/dev/null || echo "$line" >> "$file"
}

have () { command -v "$1" >/dev/null 2>&1; }

echo "[*] Using shell rc: $SHELL_RC"

# Alias: k=kubectl (persistent)
mkdir -p "$(dirname "$SHELL_RC")"
add_line_once "# kubectl QoL" "$SHELL_RC"
add_line_once "alias k=kubectl" "$SHELL_RC"

# Package manager detection
PKG="unknown"
if have yay; then PKG="yay"; fi
if [[ "$PKG" == "unknown" && "$OSTYPE" == "darwin"* ]] && have brew; then PKG="brew"; fi
if [[ "$PKG" == "unknown" ]] && have apt; then PKG="apt"; fi
if [[ "$PKG" == "unknown" ]] && have pacman; then PKG="pacman"; fi

echo "[*] Package manager: $PKG"

# Install kubectx / kubens / kubecolor
case "$PKG" in
  yay)
    echo "[*] Installing with yay..."
    yay -S --noconfirm kubectx kubecolor
    ;;
  brew)
    echo "[*] Installing with Homebrew..."
    brew update
    brew install kubectx kubens kubecolor
    ;;
  apt)
    echo "[*] Installing with apt..."
    sudo apt update
    sudo apt install -y kubectx
    # Using webi.sh for kubens on Debian-based systems
    curl -sS https://webi.sh/kubens | sh
    if [[ -f "${HOME}/.config/envman/PATH.env" ]]; then
      add_line_once "source ~/.config/envman/PATH.env" "$SHELL_RC"
    fi
    # Install kubecolor for apt
    if ! have kubecolor; then
      sudo apt-get install -y wget dpkg
      ver="$(wget -qO- https://kubecolor.github.io/packages/deb/version)"
      arch="$(dpkg --print-architecture)"
      wget -O /tmp/kubecolor.deb "https://kubecolor.github.io/packages/deb/pool/main/k/kubecolor/kubecolor_${ver}_${arch}.deb"
      sudo dpkg -i /tmp/kubecolor.deb || sudo apt-get -f install -y
    fi
    ;;
  pacman)
    echo "[*] Installing with pacman..."
    sudo pacman -Sy --noconfirm kubectx
    echo "[!] The 'kubectx' package from the official repositories includes 'kubens'."
    echo "[!] For 'kubecolor', an AUR helper like 'yay' is recommended (e.g., 'yay -S kubecolor')."
    ;;
  *)
    echo "[!] Could not detect a supported package manager for kubectx/kubens/kubecolor."
    ;;
esac

# Install kind
echo "[*] Installing kind..."
if have kind; then
  echo "[*] kind is already installed."
else
  case "$PKG" in
    yay)
      yay -S --noconfirm kind
      ;;
    brew)
      brew install kind
      ;;
    *)
      echo "[*] Installing kind from official source..."
      OS="$(uname | tr '[:upper:]' '[:lower:]')"
      ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/aarch64/arm64/')"
      curl -Lo ./kind "https://kind.sigs.k8s.io/dl/latest/kind-${OS}-${ARCH}"
      chmod +x ./kind
      sudo mv ./kind /usr/local/bin/kind
      ;;
  esac
fi

# Wire kubecolor + quiet completions
add_line_once 'alias kubectl=kubecolor' "$SHELL_RC"
if [[ "$SHELL_RC" == *".zshrc" ]]; then
  add_line_once 'compdef kubecolor=kubectl' "$SHELL_RC"
  add_line_once 'autoload -U +X bashcompinit && bashcompinit' "$SHELL_RC"
fi
add_line_once 'source <(kubectl completion bash) 2>/dev/null || true' "$SHELL_RC"

# Install krew if missing
if ! command -v kubectl-krew >/dev/null 2>&1 && ! kubectl krew version >/dev/null 2>&1; then
  echo "[*] Installing krew..."
  set -x
  (
    cd "$(mktemp -d)" &&
    OS="$(uname | tr '[:upper:]' '[:lower:]')" &&
    ARCH="$(uname -m | sed -e 's/x86_64/amd64/' -e 's/arm.*$/arm/')" &&
    KREW="krew-${OS}_${ARCH}" &&
    curl -fsSLO "https://github.com/kubernetes-sigs/krew/releases/latest/download/${KREW}.tar.gz" &&
    tar zxvf "${KREW}.tar.gz" &&
    "./${KREW}" install krew
  )
  set +x
  add_line_once 'export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"' "$SHELL_RC"
else
  echo "[*] Krew already installed."
fi

# Install kubectl-ai
if kubectl krew version >/dev/null 2>&1; then
  kubectl krew install ai || true
else
  echo "[!] Could not install kubectl-ai because krew is missing."
fi

echo
echo "[✓] Done. Reload your shell:  source $SHELL_RC"
echo "    Then set your LLM API key, e.g.:  export GEMINI_API_KEY=...  (or OPENAI_API_KEY, etc.)"
