function newproj --description 'Create a project folder: newproj ae|td "name"'
    if test (count $argv) -lt 2
        echo 'usage: newproj ae|td "name"'
        return 1
    end

    set -l kind (string lower -- $argv[1])
    set -l name $argv[2]
    set -l base
    set -l ext

    switch $kind
        case ae
            set base ~/Documents/Projects/AE
            set ext aep
        case td
            set base ~/Documents/Projects/TouchDesigner
            set ext toe
        case '*'
            echo "unknown type: $kind (use ae or td)"
            return 1
    end

    set -l dir "$base/$name"
    if test -e "$dir"
        echo "already exists: $dir"
        return 1
    end

    mkdir -p "$dir/footage"; or return 1
    touch "$dir/$name.$ext"; or return 1
    open "$dir"
end
