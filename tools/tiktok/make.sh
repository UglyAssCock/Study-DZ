cd "$(dirname "$0")"; n=$1; O=../for_you/tiktok
python3 sound.py $n $2 $3 $4 $5 p; F=$(python3 -c "print(round($2*30))")
PAGE=gen.html node film.js $n 0 $F part/$n.mp4 || { echo "FAILED $n"; exit 0; }
ffmpeg -y -v error -i part/$n.mp4 -i $n.mix.wav -c:v copy -af loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000 -c:a aac -b:a 160k -t $2 -movflags +faststart $O/study-dz-tiktok-$n.mp4 && rm -f part/$n.mp4 $n.mix.wav && echo "done $n $(date +%T)"
