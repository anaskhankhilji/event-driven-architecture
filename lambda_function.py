import json
import urllib.request
import boto3
from datetime import datetime

def lambda_handler(event, context):
    # 1. Fetch data from JSONPlaceholder API
    api_url = "https://jsonplaceholder.typicode.com/users"
    
    with urllib.request.urlopen(api_url) as response:
        data = response.read()
        users = json.loads(data)
    
    # 2. Prepare S3 client and file details
    s3 = boto3.client('s3')
    bucket_name = "lambda-pipeline-as"
    timestamp = datetime.utcnow().strftime("%Y%m%d_%H%M%S")
    file_name = f"users_{timestamp}.json"
    
    # 3. Upload the fetched data to S3
    s3.put_object(
        Bucket=bucket_name,
        Key=f"raw/{file_name}",
        Body=json.dumps(users, indent=2),
        ContentType='application/json'
    )
    
    return {
        'statusCode': 200,
        'body': json.dumps(f'Successfully uploaded {file_name} to S3')
    }
