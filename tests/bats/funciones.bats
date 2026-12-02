#!/usr/bin/env bats
# bash-toolkit/lib/funciones.sh: log, estados de Nagios y check_tcp.

setup() {
    LIB="$BATS_TEST_DIRNAME/../../bash-toolkit/lib/funciones.sh"
    export SCRIPT_LOG="$BATS_TEST_TMPDIR/logs/prueba.log"
    export COLOR=0
}

@test "statusToText traduce los códigos de Nagios" {
    run bash -c "source '$LIB'; statusToText 0; statusToText 1; statusToText 2; statusToText 7"
    [ "$status" -eq 0 ]
    [ "$output" = $'OK\nWARNING\nCRITICAL\nUNKNOWN' ]
}

@test "log crea el directorio y escribe en el fichero" {
    run bash -c "source '$LIB'; log ERROR 'algo falló'"
    [ "$status" -eq 0 ]
    [[ "$output" == *"[ERROR] algo falló"* ]]
    grep -q '\[ERROR\] algo falló' "$SCRIPT_LOG"
}

@test "log DEBUG no sale por pantalla salvo con DEBUG=1" {
    run bash -c "source '$LIB'; log DEBUG oculto"
    [[ "$output" != *oculto* ]]
    run bash -c "DEBUG=1; source '$LIB'; log DEBUG visible"
    [[ "$output" == *visible* ]]
}

@test "nagiosFormat imprime la línea y sale con el código del estado" {
    run bash -c "source '$LIB'; nagiosFormat 1 'disco al 85 %' 'uso=85%'"
    [ "$status" -eq 1 ]
    [[ "${lines[0]}" == "WARNING: disco al 85 % | uso=85%" ]]
}

@test "nagiosFormat con un estado desconocido sale con 3" {
    run bash -c "source '$LIB'; nagiosFormat 9 'raro'"
    [ "$status" -eq 3 ]
    [[ "${lines[0]}" == "UNKNOWN: raro" ]]
}

@test "check_tcp sin TCP_HOST ni TCP_PORT devuelve 2" {
    run bash -c "source '$LIB'; check_tcp"
    [ "$status" -eq 2 ]
}

@test "check_tcp distingue un puerto abierto de uno cerrado" {
    python3 -c '
import socket, sys
s = socket.socket(); s.bind(("127.0.0.1", 0)); s.listen()
print(s.getsockname()[1], flush=True)
sys.stdin.read()
' > "$BATS_TEST_TMPDIR/puerto" < <(sleep 20) &
    for _ in $(seq 50); do [ -s "$BATS_TEST_TMPDIR/puerto" ] && break; sleep 0.1; done
    puerto=$(cat "$BATS_TEST_TMPDIR/puerto")
    run bash -c "source '$LIB'; TCP_HOST=127.0.0.1 TCP_PORT=$puerto CONNECTION_TIMEOUT=2 check_tcp"
    [ "$status" -eq 0 ]
    kill %1 2>/dev/null || true
    run bash -c "source '$LIB'; TCP_HOST=127.0.0.1 TCP_PORT=1 CONNECTION_TIMEOUT=2 check_tcp"
    [ "$status" -eq 1 ]
}
