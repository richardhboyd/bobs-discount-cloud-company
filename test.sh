#!/bin/bash
export API_KEY="SOME_API_KEY"
export DATABASE_ID=$(curl -H "Content-Type: application/json" -H "api_key: ${API_KEY}" -d '{"name":"bobs"}' -X POST https://api.us-east-1.whybobs.com/database | jq -r '.id')
echo $DATABASE_ID
sleep 5
echo "listing databases"
curl -H "Content-Type: application/json" -H "api_key: $API_KEY" -X GET https://api.us-east-1.whybobs.com/database
sleep 5
echo -e "\nadding entry to $DATABASE_ID"
curl -H "Content-Type: application/json" -H "api_key: $API_KEY" -d '{"key":"richard","value":"boyd"}' -X POST https://api.us-east-1.whybobs.com/database/${DATABASE_ID}/items
sleep 5
echo -e "\ndeleting entry from $DATABASE_ID"
curl -H "Content-Type: application/json" -H "api_key: $API_KEY" -X DELETE "https://api.us-east-1.whybobs.com/database/$DATABASE_ID/items?key=richard"
sleep 5
echo -e "\ndeleting database: $DATABASE_ID"
curl -H "Content-Type: application/json" -H "api_key: $API_KEY" -X DELETE https://api.us-east-1.whybobs.com/database/$DATABASE_ID
echo -e "\ndone"