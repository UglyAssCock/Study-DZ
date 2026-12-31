# film1.sh ID NAME: join, film, contact sheet
cd "$(dirname "$0")"; set -e
python3 joinlines.py $1 ../ov/$1 "$(cat ../ov/$1.n)"
bash finish.sh $1 ../for_you/tiktok/$2.mp4
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 ../for_you/tiktok/$2.mp4)
ffmpeg -v error -y -i ../for_you/tiktok/$2.mp4 -vf "fps=20/$D,scale=300:-1,tile=7x3" -frames:v 1 look/$1.film.png
echo DONE $1 $D
