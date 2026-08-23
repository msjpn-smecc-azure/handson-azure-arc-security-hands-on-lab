#!/usr/bin/env bash

set -u

TIMEOUT_SECONDS="${TIMEOUT_SECONDS:-15}"
PUBLIC_ENDPOINTS="aka.ms
download.microsoft.com
packages.microsoft.com
login.windows.net
login.microsoftonline.com
japaneast.login.microsoft.com
pas.windows.net
management.azure.com
guestnotificationservice.azure.com
japaneast.servicebus.windows.net
dc.services.visualstudio.com
graph.microsoft.com
www.microsoft.com
dls.microsoft.com"
PRIVATE_LINK_ENDPOINTS="gbl.his.arc.azure.com
agentserviceapi.guestconfiguration.azure.com"

if ! command -v curl >/dev/null 2>&1 ||
  ! command -v getent >/dev/null 2>&1 ||
  ! command -v timeout >/dev/null 2>&1; then
  echo "ERROR: curl, getent, and timeout are required." >&2
  exit 2
fi

overall_status=0
test_endpoints() {
  section_name="$1"
  endpoints="$2"

  echo "$section_name"
  printf "%-42s %-6s %-8s %-16s\n" "Endpoint" "DNS" "TCP443" "HTTPS"
  printf "%-42s %-6s %-8s %-16s\n" "--------" "---" "------" "-----"

  for host in $endpoints; do
    dns_status="NG"
    tcp_status="NG"
    https_status="NG"

    if getent ahosts "$host" >/dev/null 2>&1; then
      dns_status="OK"
    fi

    if [ "$dns_status" = "OK" ] &&
      timeout "$TIMEOUT_SECONDS" bash -c "</dev/tcp/$host/443" 2>/dev/null; then
      tcp_status="OK"
    fi

    if [ "$dns_status" = "OK" ]; then
      http_code="$(
        curl --silent --show-error --output /dev/null \
          --write-out "%{http_code}" \
          --connect-timeout "$TIMEOUT_SECONDS" \
          --max-time "$TIMEOUT_SECONDS" \
          -I "https://$host/" 2>/dev/null
      )"
      curl_status=$?
      if [ "$curl_status" -eq 0 ]; then
        https_status="OK ($http_code)"
      fi
    fi

    printf "%-42s %-6s %-8s %-16s\n" \
      "$host" "$dns_status" "$tcp_status" "$https_status"

    if [ "$dns_status" != "OK" ] || [ "$tcp_status" != "OK" ] ||
      [ "$https_status" = "NG" ]; then
      overall_status=1
    fi
  done
}

test_endpoints "Public endpoints" "$PUBLIC_ENDPOINTS"
echo
test_endpoints "Private Link endpoints" "$PRIVATE_LINK_ENDPOINTS"

if [ "${RUN_AGENT_CHECK:-false}" = "true" ]; then
  if command -v azcmagent >/dev/null 2>&1; then
    echo
    echo "azcmagent check"
    azcmagent check
  else
    echo "ERROR: azcmagent was not found." >&2
    overall_status=1
  fi
fi

exit "$overall_status"
