n=$1; f=study-dz-tiktok-$n.mp4; V=../../tiktok/look/v
d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $f); s=$(ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,nb_frames,duration -of csv=p=0 $f|tr '\n' ' ')
l=$(ffmpeg -nostats -i $f -vn -af ebur128=peak=true -f null - 2>&1 | grep -E "^ +(I|Peak):"|tail -2|tr -s ' \n' ' ')
echo "$n $d | $s | $l"
ffmpeg -v error -y -i $f -vf "fps=8/$d,scale=270:-1,tile=8x1" -frames:v 1 $V/$n.png
