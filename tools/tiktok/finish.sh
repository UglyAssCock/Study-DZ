# finish.sh ID OUT: sound, film in 4 parts, join, loudness, numbers to check
set -e; ID=$1; OUT=$2; read L P M W < <(node lists.js $ID); echo "$L | $M | $W"
python3 sound.py $ID $L $P $M $W p
N=$(python3 -c "print(int($L*30))"); Q=$((N/4+1)); pids=
for i in 0 1 2 3; do E=$(( (i+1)*Q<N ? (i+1)*Q : N )); PAGE=full.html node film.js $ID $((i*Q)) $E $ID.$i.mp4 & pids="$pids $!"; done; for p in $pids; do wait $p; done
for i in 0 1 2 3; do echo "file '$PWD/$ID.$i.mp4'"; done > $ID.txt.list
ffmpeg -v error -y -f concat -safe 0 -i $ID.txt.list -i $ID.mix.wav -map 0:v -map 1:a -c:v copy -af loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000 -c:a aac -b:a 160k -shortest -movflags +faststart $OUT
rm $ID.0.mp4 $ID.1.mp4 $ID.2.mp4 $ID.3.mp4 $ID.mix.wav
ffprobe -v error -show_entries stream=width,height,nb_frames,duration -of csv=p=0 $OUT; ffmpeg -hide_banner -i $OUT -af ebur128 -vn -f null - 2>&1 | grep -E '^ +I:' | tail -1; ls -la $OUT; echo FINISHED
