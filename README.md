# Kubectl QoL Tools

A collection of quality-of-life tools for `kubectl`.

## Installation

### Linux / macOS

```bash
./install.sh
```

### Windows

```powershell
./install.ps1
```

## Features

This script installs and configures the following tools to improve your `kubectl` experience:

- **`k` alias**: A shorter alias for the `kubectl` command.
- **`kubectx`**: Easily switch between different Kubernetes contexts.
- **`kubens`**: Easily switch between different Kubernetes namespaces.
- **`kind`**: A tool for running local Kubernetes clusters using Docker container "nodes".
- **`kubecolor`**: Colorizes the output of `kubectl` commands for better readability.
- **`krew`**: A plugin manager for `kubectl`, used to install and manage `kubectl` plugins.
- **`kubectl-ai`**: A `krew` plugin that allows you to interact with your Kubernetes cluster using natural language.

After running the installation script, you will need to reload your shell's configuration file (e.g., `.bashrc`, `.zshrc`, or your PowerShell profile) for the changes to take effect.

For `kubectl-ai`, you will also need to set your LLM API key as an environment variable (e.g., `GEMINI_API_KEY`).

## Contributing

Pull requests are welcome. For major changes, please open an issue first to discuss what you would like to change.
