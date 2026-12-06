#!/bin/sh

if [ "$#" -ne 1 ]; then
    echo "Expected one URL to open in the host browser." >&2
    exit 2
fi

case "$1" in
    http://*|https://*) ;;
    *)
        echo "Only HTTP(S) URLs can be opened in the host browser." >&2
        exit 2
        ;;
esac

LC_ALL=C
export LC_ALL
case "$1" in
    *[![:print:]]*)
        echo "The URL contains non-printable characters." >&2
        exit 2
        ;;
esac

if [ -t 2 ]; then
    printf '\nOpen this URL in your host browser: %s\n' "$1" >&2
elif (printf '\nOpen this URL in your host browser: %s\n' "$1" > /dev/tty) 2>/dev/null; then
    :
else
    parent_terminal=$(readlink "/proc/$PPID/fd/1" 2>/dev/null || true)
    case "$parent_terminal" in
        /dev/pts/[0-9]*)
            if [ -c "$parent_terminal" ] &&
                (printf '\nOpen this URL in your host browser: %s\n' "$1" > "$parent_terminal") 2>/dev/null; then
                exit 0
            fi
            ;;
    esac
    printf 'No terminal is available; open this URL in your host browser: %s\n' "$1" >&2
    exit 1
fi
