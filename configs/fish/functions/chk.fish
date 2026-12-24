function chk --description 'кодек и размер файлов'
    for f in $argv
        set -l codec (ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,profile -of csv=p=0 $f)
        set -l size (du -h $f | cut -f1 | string trim)
        echo "$f: $codec, $size"
    end
end
