# hermes-server
Setup and health scripts for running the Hermes agent 24/7 on a Mac mini: start-up checks, Telegram gateway setup, gateway watchdog. Secrets are read from ~/.hermes/.env, never stored here.
## Run
    bash baslat.sh          # health check + Telegram notice
    bash telegram-kur.sh    # one-time Telegram bot setup
    bash adim5-dogrula.sh   # verify install
