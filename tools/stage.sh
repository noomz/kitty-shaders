#!/bin/sh
# Runs inside the kitty under test. Draws sample text, then turns each line that
# shoot.sh types (kitten @ send-text) into terminal output. Typed lines never echo.
#   go <row> <col>   move the cursor
#   bell             print BEL
#   seq <n>          print n numbered lines at once
#   scroll <n>       print n numbered lines, 20 ms apart
#   fill             redraw the sample text
# The first argument labels the text, so two panes or tabs look different.
label="${1:-1}"
stty -echo
fill() {
    printf '\033[2J\033[H'
    i=1
    while [ $i -le 14 ]; do
        printf '\033[3%dm%02d\033[0m  pane %s: the quick brown fox jumps over the lazy dog %d\n' $(( (i + label) % 6 + 1 )) $i "$label" $i
        i=$(( i + 1 ))
    done
    printf '\033[1m$\033[0m ls -la ~/.config/kitty/shaders\n'
    printf '\033[H'
}
fill
while IFS= read -r line; do
    set -- $line
    case "${1:-}" in
        go) printf '\033[%d;%dH' "$2" "$3" ;;
        bell) printf '\a' ;;
        seq) seq "$2" ;;
        scroll) i=1; while [ $i -le "$2" ]; do echo "line $i of the scroll test"; sleep 0.02; i=$(( i + 1 )); done ;;
        fill) fill ;;
    esac
done
