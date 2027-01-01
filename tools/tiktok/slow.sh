# slow.sh ID n n …: these sentences heard at normal speed and at three quarters
cd /tmp/claude-0/s/958958606455/scratchpad/ov; I=$1; shift; F=; for k in "$@"; do ffmpeg -v error -y -i $I/$k.wav -af atempo=.75 x_slow$k.wav; F="$F $I/$k.wav x_slow$k.wav"; done; ../wh/bin/python words.py $F | cut -c1-230; for k in "$@"; do rm x_slow$k.wav; done
