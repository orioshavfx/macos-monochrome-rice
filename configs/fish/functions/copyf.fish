function copyf --description 'положить файл в буфер обмена (как Cmd+C в Finder)'
    if not test -e "$argv[1]"
        echo "нет такого файла: $argv[1]"
        return 1
    end
    osascript -l JavaScript \
        -e 'function run(argv) {' \
        -e '  ObjC.import("AppKit")' \
        -e '  const pb = $.NSPasteboard.generalPasteboard' \
        -e '  pb.clearContents' \
        -e '  pb.writeObjects($.NSArray.arrayWithObject($.NSURL.fileURLWithPath(argv[0])))' \
        -e '}' (path resolve $argv[1]) >/dev/null
    and echo "в буфере: $argv[1], жми Cmd+V"
end
