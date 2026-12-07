# WSL-specific configuration

PROMPT_PREFIX="\[\e[1;33m\]WSL\[\e[m\] "

# WSL NVIDIA libs (driver lives on the Windows side) + CUDA toolkit
export PATH="/usr/local/cuda/bin:/usr/lib/wsl/lib:$PATH"
export LD_LIBRARY_PATH="/usr/local/cuda/lib64:${LD_LIBRARY_PATH:-}"

# Ensure Windows interop works over SSH (WSL init sets this automatically
# for interactive sessions, but not for SSH sessions)
if [[ -z "$WSL_INTEROP" ]]; then
  for sock in /run/WSL/*_interop; do
    [[ -S "$sock" ]] && export WSL_INTEROP="$sock" && break
  done
fi
[[ -d "/mnt/c/Windows/System32" ]] && export PATH="$PATH:/mnt/c/Windows/System32/WindowsPowerShell/v1.0"
[[ -d "/mnt/c/Program Files/PowerShell/7" ]] && export PATH="$PATH:/mnt/c/Program Files/PowerShell/7"
# Windows git as `git.exe` (bash never resolves `git` to it, so WSL git is not shadowed).
# Use it for checkouts under /mnt/c: Git for Windows' autocrlf makes WSL git see every file there as changed.
[[ -d "/mnt/c/Program Files/Git/cmd" ]] && export PATH="$PATH:/mnt/c/Program Files/Git/cmd"
