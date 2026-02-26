# start local
$containerRunning = docker ps --filter "name=localstack" --filter "status=running" -q

if (-not $containerRunning)
{
docker run -d `
  --rm -it `
  -p 127.0.0.1:4566:4566 `
  -p 127.0.0.1:4510-4559:4510-4559 `
  -v /var/run/docker.sock:/var/run/docker.sock `
  --name localstack `
  localstack/localstack
}

# Upload a file to 'upload-bucket'
awslocal s3 cp "C:\Users\joe.pringle\Downloads\NextjsProjects\pringle-solution\resources\test-file-input.md" s3://uploads-bucket/

# List all files in 'gallery-bucket'
awslocal s3 ls s3://gallery-bucket/