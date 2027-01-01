# Copy to terraform.tfvars. Do not commit terraform.tfvars.

aws_region  = "us-east-1"
environment = "dev"
application = "cdec-alpha-terraform-state-3345"

acm_certificate_arn = "arn:aws:acm:us-east-1:726921318059:certificate/8db8c78b-2465-461e-8b86-baadd9598bc7"

# Use a domain you own — example.com is reserved by AWS and will fail
dns_zone_name   = "manishamitmisku.space"
dns_record_name = "www.manishamitmisku.space"
