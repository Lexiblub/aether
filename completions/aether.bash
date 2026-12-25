# Tab completion for bash. 'aether complete' knows what fits
_aether() {
    local word="${COMP_WORDS[COMP_CWORD]}" row
    COMPREPLY=()
    while IFS= read -r row; do
        row="${row%%$'\t'*}"
        [[ "$row" != "$word"* ]] || COMPREPLY+=("$row")
    done < <(aether complete "${COMP_WORDS[@]:1:COMP_CWORD-1}" 2>/dev/null)
}
complete -o default -F _aether aether
