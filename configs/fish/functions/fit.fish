function fit --description 'сжать видео под размер: fit файл [МБ=20]'
    set -l f $argv[1]
    set -l mb 20
    set -q argv[2]; and set mb $argv[2]
    set -l base (path change-extension '' $f)
    set -l out "$base"_"$mb"mb.mp4
    if test -e $out
        echo "уже есть: $out (в буфер: copyf '$out')"
        return 1
    end
    set -l dur (ffprobe -v error -show_entries format=duration -of csv=p=0 $f)
    or return 1
    set -l vk (math -s0 "$mb * 8000 * 0.95 / $dur - 128")
    if test $vk -lt 100
        echo "слишком длинное видео для $mb МБ"
        return 1
    end
    set -l tmp (mktemp -d)
    set -l v -hide_banner -loglevel warning -stats -i $f \
        -map 0:v:0 -map '0:a:0?' -vf 'scale=trunc(iw/2)*2:trunc(ih/2)*2' \
        -c:v libx264 -b:v "$vk"k -pix_fmt yuv420p -passlogfile $tmp/p
    ffmpeg -y $v -pass 1 -an -f null /dev/null
    and ffmpeg -n $v -pass 2 -c:a aac -b:a 128k -movflags +faststart $out
    set -l rc $status
    rm -rf $tmp
    test $rc -eq 0; and copyf $out   # сразу в буфер: Cmd+V в Telegram
    return $rc
end
