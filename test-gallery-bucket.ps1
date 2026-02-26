$planFile = "tfplan"

# check localstack is running
# start localstack if not running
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

# run `terraform format` on solution
terraform fmt

# plan and apply the terraform deployment
$planFile = "tfplan"
terraform plan -out=$planFile
terraform apply $planFile

# print bucket names
$galleryArn = terraform output gallery_arn
$uploadsArn = terraform output uploads_arn

Write-Output "gallery arn is ${galleryArn}"
Write-Output "uploads arn is ${uploadsArn}"