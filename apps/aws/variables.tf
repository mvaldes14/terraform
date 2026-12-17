variable "region" {
  type        = string
  description = "AWS region for resources"
  default     = "us-east-1"
}

variable "environment" {
  type        = string
  description = "Environment name, applied to every resource via default_tags"
  default     = "homelab"
}

variable "clickhouse_instance_type" {
  type        = string
  description = "Instance type for experimental ClickHouse host"
  default     = "m7i.4xlarge"
}
