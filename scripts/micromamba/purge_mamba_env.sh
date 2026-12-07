#!/bin/bash

# Usage: source ~/scripts/micromamba/purge_mamba_env.sh [python_version]
_is_sourced=0
[[ "${BASH_SOURCE[0]}" != "${0}" ]] && _is_sourced=1

env_name="${CONDA_DEFAULT_ENV:-}"
if [[ -z "$env_name" || "$env_name" == "base" ]]; then
  echo "Error: active Micromamba environment is empty or 'base'." >&2
  if (( _is_sourced )); then
    unset _is_sourced
    return 1
  fi
  exit 1
fi

default_python_version="3.14"
python_version="${1:-$default_python_version}"

# Deactivate, delete, recreate with uv, and reactivate
if (( _is_sourced )); then
  micromamba deactivate
  micromamba env remove -y -n "$env_name"
  micromamba create -y -n "$env_name" -c conda-forge "python=$python_version" uv
  micromamba activate "$env_name"
else
  mamba_bin="${MAMBA_EXE:-$HOME/.local/bin/micromamba}"
  "$mamba_bin" env remove -y -n "$env_name"
  "$mamba_bin" create -y -n "$env_name" -c conda-forge "python=$python_version" uv
  echo "Recreated '$env_name' (Python $python_version + uv). Run: micromamba activate $env_name"
fi
unset _is_sourced
