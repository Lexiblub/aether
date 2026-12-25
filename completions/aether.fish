# Tab completion for fish. 'aether complete' knows what fits
complete -c aether -f -a '(aether complete (commandline -opc)[2..] 2>/dev/null)'
complete -c aether -n '__fish_seen_subcommand_from wallpaper edit backup restore' -F
