function toprores --description 'видео -> ProRes 422 HQ'
    for f in $argv
        set -l base (path change-extension '' $f)
        # все звуковые дорожки, кроме тех, что ffmpeg не умеет читать (apac с айфона)
        set -l maps -map 0:v:0
        for i in (ffprobe -v error -select_streams a -show_entries stream=index,codec_name -of csv=p=0 $f | string match '*,*' | string match -v -r 'apac|unknown|none' | string replace -r ',.*' '')
            set -a maps -map 0:$i
        end
        ffmpeg -hide_banner -loglevel warning -stats -n -i $f \
            $maps -fps_mode cfr \
            -c:v prores_videotoolbox -profile:v hq -c:a pcm_s24le \
            "$base"_prores.mov
    end
end
