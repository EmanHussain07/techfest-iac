output "web_public_ips" {
  description = "Public IP addresses of the web servers (Ansible connects to these)."
  value       = aws_instance.web[*].public_ip
}

output "web_private_ips" {
  description = "Private IP addresses of the web servers (the load balancer sends traffic to these)."
  value       = aws_instance.web[*].private_ip
}

output "lb_public_ip" {
  description = "Public IP address of the Nginx load balancer."
  value       = aws_instance.lb.public_ip
}

output "website_url" {
  description = "Open this address in the browser."
  value       = "http://${aws_instance.lb.public_ip}"
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "ssh_allowed_from" {
  description = "The only address that may use SSH."
  value       = local.admin_cidr
}
