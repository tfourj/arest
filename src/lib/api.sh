api_request() {
  local method=$1 path=$2 payload=${3-} response status
  response=$(mktemp) || error "Could not create a temporary file."

  if [[ -n $payload ]]; then
    status=$(curl --silent --show-error --output "$response" --write-out '%{http_code}' \
      --request "$method" --header 'Accept: application/json' \
      --header 'Content-Type: application/json' --data "$payload" "$API_BASE_URL$path") || {
      rm -f "$response"
      error "Network request failed."
    }
  else
    status=$(curl --silent --show-error --output "$response" --write-out '%{http_code}' \
      --request "$method" --header 'Accept: application/json' "$API_BASE_URL$path") || {
      rm -f "$response"
      error "Network request failed."
    }
  fi

  if [[ ! $status =~ ^2 ]]; then
    printf 'arest: API request failed with status %s: %s\n' "$status" "$(<"$response")" >&2
    rm -f "$response"
    exit 1
  fi

  cat "$response"
  rm -f "$response"
}
