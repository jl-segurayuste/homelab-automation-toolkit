#!/usr/bin/env bats
# openvpn/check-vpn-certs: códigos de salida 0/1/2 con una PKI de prueba.

setup() {
    SCRIPT="$BATS_TEST_DIRNAME/../../openvpn/check-vpn-certs/check-vpn-certs.sh"
    export CERT_DIR="$BATS_TEST_TMPDIR/issued"
    mkdir -p "$CERT_DIR"
}

cert() {  # cert NOMBRE DIAS
    openssl req -x509 -newkey rsa:2048 -nodes -subj "/CN=$1" -days "$2" \
        -keyout "$BATS_TEST_TMPDIR/$1.key" -out "$CERT_DIR/$1.crt" 2>/dev/null
}

@test "sin la carpeta sale con 2" {
    CERT_DIR="$BATS_TEST_TMPDIR/no-existe" run bash "$SCRIPT"
    [ "$status" -eq 2 ]
}

@test "carpeta sin certificados sale con 2" {
    run bash "$SCRIPT"
    [ "$status" -eq 2 ]
}

@test "certificados vigentes: sale con 0" {
    cert servidor 365
    cert portatil 800
    run bash "$SCRIPT"
    [ "$status" -eq 0 ]
    [[ "$output" == *"[OK] servidor"* && "$output" == *"2 OK"* ]]
}

@test "uno a punto de caducar: aviso y sale con 1" {
    cert servidor 365
    cert movil 10
    WARN_DAYS=30 run bash "$SCRIPT"
    [ "$status" -eq 1 ]
    [[ "$output" == *"[AVISO] movil"* ]]
}

@test "un .crt que no es un certificado cuenta como problema" {
    cert servidor 365
    echo "no soy un certificado" > "$CERT_DIR/roto.crt"
    run bash "$SCRIPT"
    [ "$status" -eq 1 ]
    [[ "$output" == *"[ILEGIBLE] roto"* ]]
}
