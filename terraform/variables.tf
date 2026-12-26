variable "region" {
  description = "AWS region where everything is created."
  type        = string
  default     = "ap-south-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.region))
    error_message = "The region must look like ap-south-1 or us-east-1."
  }
}

variable "project_name" {
  description = "Short project name, used in resource names and tags."
  type        = string
  default     = "techfest"
}

variable "environment" {
  description = "Environment name, used in resource names and tags."
  type        = string
  default     = "dev"
}

variable "owner" {
  description = "Owner tag, so everybody knows whose resources these are."
  type        = string
  default     = "student"
}

variable "instance_type" {
  description = "EC2 size for the web servers and the load balancer."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = contains(["t2.micro", "t3.micro"], var.instance_type)
    error_message = "Only free-tier sizes are allowed: t2.micro or t3.micro."
  }
}

variable "server_count" {
  description = "Number of web servers behind the load balancer."
  type        = number
  default     = 2

  validation {
    condition     = var.server_count >= 2 && var.server_count <= 4
    error_message = "server_count must be between 2 and 4 (at least two servers, and a small cost limit)."
  }
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid CIDR block such as 10.0.0.0/16."
  }
}

variable "public_subnet_cidrs" {
  description = "One CIDR per public subnet. Each subnet goes into a different availability zone."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition     = length(var.public_subnet_cidrs) >= 2 && alltrue([for c in var.public_subnet_cidrs : can(cidrnetmask(c))])
    error_message = "Give at least two valid subnet CIDR blocks."
  }
}

variable "public_key_path" {
  description = "Path of the SSH PUBLIC key that is installed on the servers. The private key never goes into Terraform."
  type        = string
  default     = "~/.ssh/techfest_key.pub"
}

variable "admin_cidr" {
  description = "CIDR that may use SSH. Leave empty to use your current public IP (found automatically)."
  type        = string
  default     = ""

  validation {
    condition     = var.admin_cidr == "" || can(cidrnetmask(var.admin_cidr))
    error_message = "admin_cidr must be empty or a valid CIDR such as 203.0.113.10/32."
  }
}
