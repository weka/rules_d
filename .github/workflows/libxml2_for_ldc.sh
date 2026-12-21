#!/usr/bin/env bash
# The prebuilt ldc2 links libxml2.so.2, and Ubuntu 26.04 (ubuntu-latest) ships only libxml2.so.16.
# ldc2 runs with it under the old name, warning "no version information available" on each run.
set -euo pipefail

[[ "$(uname -s)" == Linux ]] || exit 0
lib=/usr/lib/x86_64-linux-gnu
[[ -e "$lib/libxml2.so.2" ]] && exit 0
if [[ ! -e "$lib/libxml2.so.16" ]]; then
    sudo apt-get update -q
    sudo apt-get install -y -q libxml2-16
fi
sudo ln -s libxml2.so.16 "$lib/libxml2.so.2"
