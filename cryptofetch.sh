#!/usr/bin/env bash
# ╔═══════════════════════════════════════════════════════════╗
# ║              cryptofetch - by claude                      ║
# ║     Cryptography Library & Hardware Scanner               ║
# ╚═══════════════════════════════════════════════════════════╝

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
WHITE='\033[1;37m'
GRAY='\033[0;90m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# Accent colors
LIME='\033[38;5;118m'
ORANGE='\033[38;5;214m'
PURPLE='\033[38;5;135m'
TEAL='\033[38;5;51m'
PINK='\033[38;5;213m'
GOLD='\033[38;5;220m'

# ── Helpers ──────────────────────────────────────────────────

found()    { echo -e "  ${GREEN}✔${RESET}  ${WHITE}$1${RESET}${GRAY} — ${RESET}${CYAN}$2${RESET}"; }
missing()  { echo -e "  ${GRAY}✘  $1${RESET}"; }
header()   { echo -e "\n${BOLD}${PURPLE}$1${RESET}"; echo -e "${GRAY}$(printf '─%.0s' {1..55})${RESET}"; }
info()     { echo -e "  ${TEAL}→${RESET}  ${WHITE}$1${RESET}  ${GRAY}$2${RESET}"; }
warn()     { echo -e "  ${ORANGE}⚠${RESET}  ${YELLOW}$1${RESET}"; }
hw_yes()   { echo -e "  ${LIME}⚡${RESET}  ${WHITE}$1${RESET}  ${LIME}[HARDWARE]${RESET}  ${GRAY}$2${RESET}"; }
hw_no()    { echo -e "  ${GRAY}○  $1  [software fallback]${RESET}"; }

get_version() {
    local cmd="$1"
    if command -v "$cmd" &>/dev/null; then
        "$cmd" 2>&1 | head -1
    fi
}

pkg_version() {
    local lib="$1"
    pkg-config --modversion "$lib" 2>/dev/null
}

ldconfig_check() {
    ldconfig -p 2>/dev/null | grep -i "$1" | awk '{print $NF}' | head -1
}

dpkg_version() {
    dpkg -s "$1" 2>/dev/null | grep '^Version:' | awk '{print $2}'
}

rpm_version() {
    rpm -q "$1" 2>/dev/null | grep -v "not installed"
}

lib_version() {
    local name="$1"
    local v
    v=$(pkg_version "$name" 2>/dev/null)
    [ -z "$v" ] && v=$(dpkg_version "$name" 2>/dev/null)
    [ -z "$v" ] && v=$(rpm_version "$name" 2>/dev/null)
    echo "$v"
}

# ── Banner ────────────────────────────────────────────────────

clear
echo ""
echo -e "${BOLD}${TEAL}"
cat << 'EOF'
   ██████╗██████╗ ██╗   ██╗██████╗ ████████╗ ██████╗
  ██╔════╝██╔══██╗╚██╗ ██╔╝██╔══██╗╚══██╔══╝██╔═══██╗
  ██║     ██████╔╝ ╚████╔╝ ██████╔╝   ██║   ██║   ██║
  ██║     ██╔══██╗  ╚██╔╝  ██╔═══╝    ██║   ██║   ██║
  ╚██████╗██║  ██║   ██║   ██║        ██║   ╚██████╔╝
   ╚═════╝╚═╝  ╚═╝   ╚═╝   ╚═╝        ╚═╝    ╚═════╝
EOF
echo -e "${RESET}"
echo -e "  ${GOLD}╔══════════════════════════════════════════════════════╗${RESET}"
echo -e "  ${GOLD}║${RESET}  ${WHITE}Cryptography Library & Hardware Intelligence Scanner${RESET}  ${GOLD}║${RESET}"
echo -e "  ${GOLD}╚══════════════════════════════════════════════════════╝${RESET}"
echo -e "  ${GRAY}  host: $(hostname)  •  user: $(whoami)  •  $(date '+%Y-%m-%d %H:%M:%S')${RESET}"
echo ""

# ── System Info ───────────────────────────────────────────────

header "  🖥  SYSTEM"
DISTRO=$(grep PRETTY_NAME /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"')
KERNEL=$(uname -r)
ARCH=$(uname -m)
info "Distro"  "$DISTRO"
info "Kernel"  "$KERNEL"
info "Arch  "  "$ARCH"

# ── TLS / SSL Libraries ───────────────────────────────────────

header "  🔒  TLS / SSL LIBRARIES"

# OpenSSL
if command -v openssl &>/dev/null; then
    VER=$(openssl version 2>/dev/null)
    FIPS=$(openssl version -f 2>/dev/null | grep -i fips && echo "FIPS enabled" || echo "")
    found "OpenSSL" "$VER"
    [ -n "$FIPS" ] && echo -e "     ${LIME}  └─ FIPS mode: enabled${RESET}"
else
    missing "OpenSSL"
fi

# LibreSSL
if command -v libressl &>/dev/null; then
    found "LibreSSL" "$(libressl version 2>/dev/null)"
else
    missing "LibreSSL"
fi

# GnuTLS
if command -v gnutls-cli &>/dev/null; then
    found "GnuTLS" "$(gnutls-cli --version 2>/dev/null | head -1)"
else
    V=$(pkg_version gnutls)
    [ -n "$V" ] && found "GnuTLS" "$V" || missing "GnuTLS"
fi

# mbedTLS
V=$(pkg_version mbedtls 2>/dev/null || dpkg_version libmbedtls-dev 2>/dev/null)
[ -n "$V" ] && found "mbedTLS" "$V" || missing "mbedTLS"

# wolfSSL
V=$(dpkg_version libwolfssl-dev 2>/dev/null || rpm_version wolfssl 2>/dev/null)
[ -n "$V" ] && found "wolfSSL" "$V" || missing "wolfSSL"

# ── Crypto Libraries ──────────────────────────────────────────

header "  🔑  CRYPTOGRAPHY LIBRARIES"

# libsodium
V=$(pkg_version libsodium 2>/dev/null)
[ -z "$V" ] && V=$(dpkg_version libsodium-dev 2>/dev/null)
[ -n "$V" ] && found "libsodium" "$V" || missing "libsodium"

# libgcrypt
V=$(pkg_version libgcrypt 2>/dev/null || pkg_version libgcrypt20 2>/dev/null)
[ -z "$V" ] && V=$(dpkg_version libgcrypt20 2>/dev/null)
[ -n "$V" ] && found "libgcrypt" "$V" || missing "libgcrypt"

# Nettle
V=$(pkg_version nettle 2>/dev/null)
[ -z "$V" ] && V=$(dpkg_version nettle-dev 2>/dev/null || dpkg_version libnettle8 2>/dev/null)
[ -n "$V" ] && found "Nettle" "$V" || missing "Nettle"

# Botan
V=$(pkg_version botan-2 2>/dev/null || dpkg_version libbotan-2-dev 2>/dev/null)
[ -n "$V" ] && found "Botan-2" "$V" || missing "Botan-2"

# Crypto++
V=$(dpkg_version libcrypto++-dev 2>/dev/null)
[ -n "$V" ] && found "Crypto++" "$V" || missing "Crypto++ (libcrypto++)"

# libtomcrypt
V=$(dpkg_version libtomcrypt-dev 2>/dev/null)
[ -n "$V" ] && found "libtomcrypt" "$V" || missing "libtomcrypt"

# ── PKI / Key Management ──────────────────────────────────────

header "  🗝  PKI & KEY MANAGEMENT"

# GnuPG
if command -v gpg &>/dev/null; then
    found "GnuPG (gpg)" "$(gpg --version 2>/dev/null | head -1)"
elif command -v gpg2 &>/dev/null; then
    found "GnuPG (gpg2)" "$(gpg2 --version 2>/dev/null | head -1)"
else
    missing "GnuPG"
fi

# NSS (Mozilla)
V=$(pkg_version nss 2>/dev/null || dpkg_version libnss3 2>/dev/null)
[ -n "$V" ] && found "Mozilla NSS" "$V" || missing "Mozilla NSS"

# PKCS#11 / p11-kit
V=$(pkg_version p11-kit-1 2>/dev/null || dpkg_version p11-kit 2>/dev/null)
[ -n "$V" ] && found "p11-kit (PKCS#11)" "$V" || missing "p11-kit (PKCS#11)"

# OpenSC
if command -v opensc-tool &>/dev/null; then
    found "OpenSC" "$(opensc-tool --version 2>/dev/null | head -1)"
else
    missing "OpenSC (smartcard)"
fi

# TPM2 tools
if command -v tpm2_getcap &>/dev/null; then
    found "TPM2-tools" "$(tpm2_getcap --version 2>/dev/null | head -1)"
else
    missing "TPM2-tools"
fi

# ── Hardware Acceleration ─────────────────────────────────────

header "  ⚡  HARDWARE CRYPTO ACCELERATION"

# AES-NI
if grep -qw aes /proc/cpuinfo 2>/dev/null; then
    hw_yes "AES-NI" "Intel/AMD hardware AES acceleration"
else
    hw_no  "AES-NI"
fi

# SHA-NI (SHA extensions)
if grep -qw sha_ni /proc/cpuinfo 2>/dev/null; then
    hw_yes "SHA-NI" "Hardware SHA1/SHA256 acceleration"
else
    hw_no  "SHA-NI"
fi

# PCLMULQDQ (carry-less multiply — used in GCM mode)
if grep -qw pclmulqdq /proc/cpuinfo 2>/dev/null; then
    hw_yes "PCLMULQDQ" "GCM/GHASH hardware acceleration"
else
    hw_no  "PCLMULQDQ"
fi

# RDRAND / RDSEED (hardware RNG)
if grep -qw rdrand /proc/cpuinfo 2>/dev/null; then
    hw_yes "RDRAND" "Hardware random number generator"
else
    hw_no  "RDRAND (hardware RNG)"
fi
if grep -qw rdseed /proc/cpuinfo 2>/dev/null; then
    hw_yes "RDSEED" "Hardware entropy seed"
else
    hw_no  "RDSEED"
fi

# AVX2 (used in ChaCha20, Poly1305 vectorized)
if grep -qw avx2 /proc/cpuinfo 2>/dev/null; then
    hw_yes "AVX2" "Vectorized ChaCha20/Poly1305 acceleration"
else
    hw_no  "AVX2"
fi

# TPM device
if [ -e /dev/tpm0 ] || [ -e /dev/tpmrm0 ]; then
    hw_yes "TPM" "Trusted Platform Module device found ($(ls /dev/tpm* 2>/dev/null | tr '\n' ' '))"
else
    hw_no  "TPM device"
fi

# HSM / PKCS#11 tokens
if ls /dev/bus/usb 2>/dev/null | grep -q .; then
    info "USB bus" "present (possible HSM/smartcard tokens)"
fi

# ── Kernel Crypto ─────────────────────────────────────────────

header "  🐧  KERNEL CRYPTO MODULES"

if [ -f /proc/crypto ]; then
    ALGOS=$(grep '^name' /proc/crypto | awk '{print $3}' | sort -u | tr '\n' '  ')
    COUNT=$(grep '^name' /proc/crypto | awk '{print $3}' | sort -u | wc -l)
    info "Total algorithms" "$COUNT registered"
    echo ""
    echo -e "  ${GRAY}$(grep '^name' /proc/crypto | awk '{print $3}' | sort -u | \
        awk 'BEGIN{ORS="  "} NR%8==0{print "\n  "} {print}')${RESET}"
else
    warn "/proc/crypto not accessible"
fi

# dm-crypt / LUKS
if command -v cryptsetup &>/dev/null; then
    found "cryptsetup/LUKS" "$(cryptsetup --version 2>/dev/null)"
else
    missing "cryptsetup/LUKS"
fi

# ── Language / Runtime Crypto ─────────────────────────────────

header "  🧬  LANGUAGE RUNTIME CRYPTO"

# Python
if command -v python3 &>/dev/null; then
    PYVER=$(python3 -c "import sys; print(sys.version.split()[0])" 2>/dev/null)
    HASCRYPTO=$(python3 -c "import cryptography; print(cryptography.__version__)" 2>/dev/null)
    HASSSL=$(python3 -c "import ssl; print(ssl.OPENSSL_VERSION)" 2>/dev/null)
    found "Python $PYVER" "ssl: $HASSSL"
    [ -n "$HASCRYPTO" ] && echo -e "     ${CYAN}  └─ cryptography lib: $HASCRYPTO${RESET}"
else
    missing "Python3"
fi

# Rust
if command -v rustc &>/dev/null; then
    found "Rust" "$(rustc --version 2>/dev/null)"
fi

# Go
if command -v go &>/dev/null; then
    found "Go" "$(go version 2>/dev/null)"
fi

# Java keytool (JCA)
if command -v keytool &>/dev/null; then
    found "Java JCA/keytool" "$(keytool 2>&1 | head -1)"
fi

# ── Entropy & RNG ─────────────────────────────────────────────

header "  🎲  ENTROPY & RANDOM"

# /dev/random, /dev/urandom
[ -e /dev/random ]  && info "/dev/random"  "available" || warn "/dev/random missing"
[ -e /dev/urandom ] && info "/dev/urandom" "available" || warn "/dev/urandom missing"
[ -e /dev/hwrng ]   && hw_yes "/dev/hwrng" "hardware RNG device present"

# Entropy pool
if [ -f /proc/sys/kernel/random/entropy_avail ]; then
    ENT=$(cat /proc/sys/kernel/random/entropy_avail)
    POOL=$(cat /proc/sys/kernel/random/poolsize 2>/dev/null || echo "?")
    if [ "$ENT" -gt 2000 ] 2>/dev/null; then
        info "Entropy pool" "${GREEN}${ENT} bits${RESET} / $POOL (healthy)"
    elif [ "$ENT" -gt 500 ] 2>/dev/null; then
        info "Entropy pool" "${YELLOW}${ENT} bits${RESET} / $POOL (moderate)"
    else
        info "Entropy pool" "${RED}${ENT} bits${RESET} / $POOL (low!)"
    fi
fi

# rngd / haveged
command -v haveged &>/dev/null && found "haveged" "entropy daemon installed"
command -v rngd    &>/dev/null && found "rngd"    "RNG daemon installed"

# ── Network / TLS tools ───────────────────────────────────────

header "  🌐  TLS / NETWORK CRYPTO TOOLS"

command -v openssl   &>/dev/null && found "openssl"   "$(openssl version)"
command -v certtool  &>/dev/null && found "certtool"  "$(certtool --version 2>/dev/null | head -1)"
command -v sslyze    &>/dev/null && found "sslyze"    "$(sslyze --version 2>/dev/null | head -1)"
command -v testssl   &>/dev/null && found "testssl"   "installed"
command -v nmap      &>/dev/null && found "nmap"      "$(nmap --version 2>/dev/null | head -1) [ssl-enum-ciphers]"
command -v curl      &>/dev/null && found "curl"      "$(curl --version 2>/dev/null | head -1)"
command -v wget      &>/dev/null && found "wget"      "$(wget --version 2>/dev/null | head -1)"

# ── Footer ────────────────────────────────────────────────────

echo ""
echo -e "  ${GOLD}╔══════════════════════════════════════════════════════╗${RESET}"
echo -e "  ${GOLD}║${RESET}  ${GRAY}cryptofetch  •  scan complete  •  $(date '+%H:%M:%S')              ${GOLD}║${RESET}"
echo -e "  ${GOLD}╚══════════════════════════════════════════════════════╝${RESET}"
echo ""
