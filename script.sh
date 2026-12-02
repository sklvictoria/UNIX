#!/bin/sh
set -eu

DIR=/shared
LOCK="$DIR/.lock"
ID=$(head -c 8 /dev/urandom | od -An -tx1 | tr -d ' \n')
N=0
STOP=
FILE=

trap 'STOP=1' TERM INT
trap '[ -z "$FILE" ] || rm -f "$FILE"' EXIT

mkdir -p "$DIR"
exec 9>"$LOCK"

while [ -z "$STOP" ]; do
    N=$((N + 1))

    # Атомарный блок: поиск имени + создание файла
    flock 9
    i=1
    while :; do
        if [ $i -lt 10 ]; then
            NAME=00$i
        elif [ $i -lt 100 ]; then
            NAME=0$i
        else
            NAME=$i
        fi
        [ -e "$DIR/$NAME" ] || break
        i=$((i + 1))
    done
    FILE="$DIR/$NAME"
    : > "$FILE"
    flock -u 9

    # Запись данных (уже вне блокировки)
    printf '%s %s\n' "$ID" "$N" > "$FILE"

    sleep 1

    rm -f "$FILE"
    FILE=

    [ -z "$STOP" ] || break
    sleep 1
done
