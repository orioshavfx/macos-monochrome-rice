function toprores --description 'видео -> ProRes 422 HQ: файлы и/или папки пачкой'
    if test (count $argv) -eq 0
        echo "toprores файл...   или   toprores папка   (текущая: toprores .)"
        return 1
    end

    # собираем очередь: из папок берём все видео, кроме своих же результатов
    set -l files
    for x in $argv
        if test -d $x
            for f in (string trim -r -c / -- $x)/*
                string match -qir '\.(mov|mp4|m4v|mkv|webm|avi|mts)$' -- $f
                and not string match -qir '(_prores(\.part)?\.mov|_\d+mb\.mp4)$' -- $f
                and set -a files $f
            end
        else if not string match -qr '_prores(\.part)?\.mov$' -- $x
            set -a files $x
        end
    end

    set -l total (count $files)
    if test $total -eq 0
        echo "конвертировать нечего"
        return 1
    end

    set -l n 0
    set -l ok 0
    set -l skipped 0
    set -l failed
    for f in $files
        set n (math $n + 1)
        set -l base (path change-extension '' $f)
        set -l out "$base"_prores.mov
        set -l part "$base"_prores.part.mov
        if test -e $out
            echo "[$n/$total] пропускаю, уже есть: $out"
            set skipped (math $skipped + 1)
            continue
        end
        echo "[$n/$total] $f"
        # все звуковые дорожки, кроме тех, что ffmpeg не умеет читать (apac с айфона)
        set -l maps -map 0:v:0
        for i in (ffprobe -v error -select_streams a -show_entries stream=index,codec_name -of csv=p=0 $f | string match '*,*' | string match -v -r 'apac|unknown|none' | string replace -r ',.*' '')
            set -a maps -map 0:$i
        end
        # пишем во временный файл: прерванный рендер не сойдёт за готовый
        if caffeinate -i ffmpeg -hide_banner -loglevel warning -stats -y -i $f \
                $maps -fps_mode cfr \
                -c:v prores_videotoolbox -profile:v hq -c:a pcm_s24le $part
            and mv $part $out
            set ok (math $ok + 1)
        else
            rm -f $part
            set -a failed $f
        end
    end

    set -l msg "ProRes: готово $ok из $total, пропущено $skipped, ошибок "(count $failed)
    echo $msg
    for f in $failed
        echo "  не вышло: $f"
    end
    osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "Terminal" sound name "Glass"' -e 'end run' $msg
    test (count $failed) -eq 0
end
