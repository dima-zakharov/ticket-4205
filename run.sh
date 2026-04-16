


git clone --branch rmcp-v1.3.0 --depth 1 https://github.com/modelcontextprotocol/rust-sdk.git /tmp/rust-sdk
cd /tmp/rust-sdk
cargo build -p mcp-server-examples --example servers_counter_streamhttp --release
/tmp/rust-sdk/target/release/examples/servers_counter_streamhttp & 
PID=$!
echo $PID
netstat -ltnp

TARGET=http://localhost:8000/mcp

#mcp-inspector --cli --method tools/list $TARGET
mcp-inspector --cli  --method tools/call --tool-name get_value $TARGET | yq .content.[0].text 
mcp-inspector --cli  --method tools/call --tool-name increment $TARGET | yq .content.[0].text 

( mcp-inspector --cli  --method tools/call --tool-name get_value $TARGET | yq .content.[0].text )
sleep 1

kill -9 $PID



DYNAMIC_JWT_SECRET=$(openssl rand -base64 32)
GUNICORN_WORKERS=1
MCPGATEWAY_UI_ENABLED=true
MCPGATEWAY_ADMIN_API_ENABLED=true
SSRF_PROTECTION_ENABLED=false
JWT_SECRET_KEY=${DYNAMIC_JWT_SECRET}
ADMIN_REQUIRE_PASSWORD_CHANGE_ON_BOOTSTRAP=false
PASSWORD_CHANGE_ENFORCEMENT_ENABLED=false

TOKEN="$(uvx --from mcp-contextforge-gateway python -m mcpgateway.utils.create_jwt_token --username admin@example.com --exp 10080 --secret $JWT_SECRET_KEY )"

uvx --from mcp-contextforge-gateway mcpgateway & 

GWPID=$!



                  if ! curl -s http://localhost:8080/health >/dev/null 2>&1; then
                    echo "ERROR: fast-time-server is not running"
                    cat fast-time-server.log
                    exit 1
                  fi

                  # Register gateway
                  echo "Registering fast_time gateway..."
                  GATEWAY_RESPONSE=$(curl -s -X POST http://localhost:4444/gateways \
                    -H "Authorization: Bearer $TOKEN" \
                    -H "Content-Type: application/json" \
                    -d '{
                      "name": "fast_time",
                      "url": "http://localhost:8080/http",
                      "transport": "STREAMABLEHTTP"
                    }')
                  echo "Gateway response: $GATEWAY_RESPONSE"

                  # Extract gateway ID (handle existing gateway)
                  if echo "$GATEWAY_RESPONSE" | grep -q "already exists"; then
                    echo "Gateway already exists, fetching existing ID..."
                    GATEWAYS=$(curl -s http://localhost:4444/gateways \
                      -H "Authorization: Bearer $TOKEN")
                    GATEWAY_ID=$(echo "$GATEWAYS" | jq -r '.[] | select(.name=="fast_time") | .id')
                  else
                    GATEWAY_ID=$(echo "$GATEWAY_RESPONSE" | jq -r '.id')
                  fi
                  echo "Gateway ID: $GATEWAY_ID"

                  # Wait for tools to sync
                  echo "Waiting for tools to sync..."
                  for i in {1..30}; do
                    TOOLS=$(curl -s http://localhost:4444/tools \
                      -H "Authorization: Bearer $TOKEN")
                    TOOL_COUNT=$(echo "$TOOLS" | jq --arg gid "$GATEWAY_ID" '[.[] | select(.gatewayId==$gid)] | length')
                    if [ "$TOOL_COUNT" -gt 0 ]; then
                      echo "Found $TOOL_COUNT tools from fast_time gateway"
                      echo "$TOOLS" | jq --arg gid "$GATEWAY_ID" '[.[] | select(.gatewayId==$gid) | .name]'
                      break
                    fi
                    echo "Waiting for tools to sync... (attempt $i)"
                    sleep 2
                  done

                  TOOLS=$(curl -s http://localhost:4444/tools \
                    -H "Authorization: Bearer $TOKEN")
                  TOOL_IDS=$(echo "$TOOLS" | jq --arg gid "$GATEWAY_ID" -c '[.[] | select(.gatewayId==$gid) | .id]')
                  echo "Tool IDs: $TOOL_IDS"

                  if [ "$TOOL_IDS" = "[]" ] || [ -z "$TOOL_IDS" ]; then
                    echo "ERROR: no tools synced from gateway"
                    exit 1
                  fi

                  # Create virtual server
                  echo "Creating virtual server..."
                  SERVER_RESPONSE=$(curl -s -X POST http://localhost:4444/servers \
                    -H "Authorization: Bearer $TOKEN" \
                    -H "Content-Type: application/json" \
                    -d "{
                      \"server\": {
                        \"id\": \"9779b6698cbd4b4995ee04a4fab38737\",
                        \"name\": \"Fast Time Server\",
                        \"description\": \"Virtual server exposing Fast Time MCP tools\",
                        \"associated_tools\": $TOOL_IDS,
                        \"associated_resources\": [],
                        \"associated_prompts\": []
                      }
                    }")
                  echo "Server response: $SERVER_RESPONSE"





kill -9 $GWPID
