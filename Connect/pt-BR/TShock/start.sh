#!/bin/bash
mkdir -p logs
if curl -fsSL --max-time 10 "https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/TShock/install.sh" -o /tmp/tshock_install.sh 2>/dev/null && [ -s /tmp/tshock_install.sh ]; then
    cp -f /tmp/tshock_install.sh ./logs/.cached_install.sh 2>/dev/null || true
    bash /tmp/tshock_install.sh | tee logs/terminal.log
elif [ -f "./logs/.cached_install.sh" ]; then
    bash ./logs/.cached_install.sh | tee logs/terminal.log
else
    export TERM=dumb
    export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=false
    export LD_LIBRARY_PATH="$(pwd):$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"
    exec ./TShock.Server -config serverconfig.txt -noupnp -logpath logs -worldselectpath saves/Worlds
fi
