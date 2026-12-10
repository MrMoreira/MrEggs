#!/bin/bash
mkdir -p logs
if curl -fsSL --max-time 10 "https://raw.githubusercontent.com/MrMoreira/MrEggs/main/Connect/pt-BR/Terraria/install.sh" -o /tmp/terraria_install.sh 2>/dev/null && [ -s /tmp/terraria_install.sh ]; then
    cp -f /tmp/terraria_install.sh ./logs/.cached_install.sh 2>/dev/null || true
    bash /tmp/terraria_install.sh | tee logs/terminal.log
elif [ -f "./logs/.cached_install.sh" ]; then
    bash ./logs/.cached_install.sh | tee logs/terminal.log
else
    export TERM=dumb
    export MONO_IOMAP=all
    export LD_LIBRARY_PATH="$(pwd)/lib64:/home/container/lib64:${LD_LIBRARY_PATH}"
    exec mono --server --gc=sgen -O=all ./TerrariaServer.exe -config serverconfig.txt
fi
