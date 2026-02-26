# plan and apply the terraform deployment
$planFile = "tfplan"
terraform plan -var 'bucket_name=testbucket' -out=$planFile
terraform apply $planFile

# open the s3 website in a browser

$endpoint = terraform output website_endpoint
$endpoint = $endpoint.Replace("`"","")

Start-Process "https://$($endpoint)"