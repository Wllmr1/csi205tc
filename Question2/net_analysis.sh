#!/usr/bin/env bash
# Network analysis of my GitHub Pages site. Runs on macOS or Linux and saves every
# command's full output under results/<timestamp>/ so the report uses real data.
#
# Usage: bash net_analysis.sh [hostname] [comparison-hostname]
#   default: wllmr1.github.io  vs  www.xjtlu.edu.cn
# Run it from your normal network (home or campus), with any VPN switched OFF.
set -uo pipefail
HOST="${1:-wllmr1.github.io}"
OTHER="${2:-www.xjtlu.edu.cn}"
OUT="results/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
run() { local name=$1; shift; echo "\$ $*" | tee "$OUT/$name.txt"; "$@" 2>&1 | tee -a "$OUT/$name.txt"; echo; }

echo "### Environment" | tee "$OUT/00_env.txt"
{ date; uname -a; echo; (ifconfig 2>/dev/null || ip addr) | grep -E "inet |flags|mtu" | head -20;
  echo; echo "Default gateway:"; (route -n get default 2>/dev/null || ip route | head -3);
  echo; echo "DNS resolvers:"; (scutil --dns 2>/dev/null | grep nameserver | sort -u || cat /etc/resolv.conf); 
  echo; echo "Public IP:"; curl -s --max-time 5 https://api.ipify.org; echo; } 2>&1 | tee -a "$OUT/00_env.txt"

echo "### 1. Domain name and IP address"
run 01_nslookup nslookup "$HOST"
run 02_dig dig "$HOST" +noall +answer +stats
run 03_dig_trace dig "$HOST" +trace
run 04_dig_aaaa dig "$HOST" AAAA +short
run 05_whois_ip bash -c "whois \$(dig +short $HOST | tail -1) | grep -iE 'orgname|org-name|netname|country|descr|origin' | head -12"

echo "### 2. Latency (ping)"
run 10_ping ping -c 30 "$HOST"
run 11_ping_other ping -c 30 "$OTHER"
run 12_ping_big ping -c 10 -s 1400 "$HOST"

echo "### 3. Route (traceroute)"
if [[ "$(uname)" == "Darwin" ]]; then
  run 20_traceroute_udp traceroute -q 2 -w 2 -m 30 "$HOST"
  run 21_traceroute_icmp traceroute -I -q 2 -w 2 -m 30 "$HOST"
  run 22_traceroute_tcp443 traceroute -P tcp -p 443 -q 2 -w 2 -m 30 "$HOST"
else
  run 20_traceroute_udp traceroute -q 2 -w 2 -m 30 "$HOST"
  run 21_traceroute_icmp sudo traceroute -I -q 2 -w 2 -m 30 "$HOST"
  run 22_traceroute_tcp443 sudo traceroute -T -p 443 -q 2 -w 2 -m 30 "$HOST"
fi
run 23_traceroute_other traceroute -q 1 -w 2 -m 30 "$OTHER"

echo "### 4. Protocols: HTTP/TLS details"
run 30_curl_verbose curl -sv -o /dev/null "https://$HOST/"
run 31_curl_headers curl -sI "https://$HOST/"
run 32_curl_http_redirect curl -sI "http://$HOST/"
run 33_curl_timing curl -s -o /dev/null -w \
 "dns_lookup:   %{time_namelookup}s\ntcp_connect:  %{time_connect}s\ntls_handshake:%{time_appconnect}s\nfirst_byte:   %{time_starttransfer}s\ntotal:        %{time_total}s\nhttp_version: %{http_version}\nremote_ip:    %{remote_ip}\nsize:         %{size_download} bytes\n" \
 "https://$HOST/"
for i in 1 2 3 4 5; do curl -s -o /dev/null -w "%{time_namelookup} %{time_connect} %{time_appconnect} %{time_starttransfer} %{time_total}\n" "https://$HOST/?r=$i"; done \
  | tee "$OUT/34_curl_timing_x5.txt"
run 35_tls_cert bash -c "echo | openssl s_client -connect $HOST:443 -servername $HOST 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName"
run 36_tls_version bash -c "echo | openssl s_client -connect $HOST:443 -servername $HOST 2>/dev/null | grep -E 'Protocol|Cipher|Server Temp Key' "
curl --http3 -sI "https://$HOST/" > /dev/null 2>&1 && run 37_curl_http3 curl --http3 -sI "https://$HOST/" || echo "(curl has no HTTP/3 support: skipped)"

echo "All outputs saved in $OUT"
