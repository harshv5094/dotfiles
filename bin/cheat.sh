#!/usr/bin/env bash
set -euo pipefail

cat <<'EOF'
 _____ _                _         _____ _     
/  __ \ |              | |       /  ___| |    
| /  \/ |__   ___  __ _| |_      \ `--.| |__  
| |   | '_ \ / _ \/ _` | __|      `--. \ '_ \ 
| \__/\ | | |  __/ (_| | |_   _  /\__/ / | | |
 \____/_| |_|\___|\__,_|\__| (_) \____/|_| |_|
                                              
                                              
EOF

if [[ -n ${1:-} ]]; then
  curl --fail --silent --show-error --proto '=https' --tlsv1.2 --max-time 30 "https://cheat.sh/$1"
else
  echo "Usage: cheat.sh <query>"
fi
