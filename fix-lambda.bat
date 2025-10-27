@echo off
echo Testing local handler...
node -e "const handler = require('./dist/handlers/putItem'); console.log('Handler type:', typeof handler.putItemHandler);"

echo.
echo Getting function configuration...
aws lambda get-function-configuration --function-name kurall-app-prod-putItemFunction --region us-east-1

echo.
echo Updating handler configuration...
aws lambda update-function-configuration --function-name kurall-app-prod-putItemFunction --handler "dist/handlers/putItem.putItemHandler" --region us-east-1

echo.
echo Testing function...
aws lambda invoke --function-name kurall-app-prod-putItemFunction --region us-east-1 --payload "{\"httpMethod\":\"POST\",\"path\":\"/items\",\"body\":\"{\\\"table\\\":\\\"thirukurral_data\\\",\\\"data\\\":{\\\"kurral_id\\\":9999,\\\"adikaram_number\\\":133,\\\"kurral_tamil\\\":\\\"Test\\\"}}\"}" test-result.json

echo.
echo Function result:
type test-result.json

del test-result.json

pause