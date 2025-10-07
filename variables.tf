variable "base_url" {
    description = "base URL to use for the API"
    type        = string
    default     = "api.us-east-1.whybobs.com"
}

variable "hash_key" {
    description = "table's hash key."
    type        = string
    default     = "username"
}

variable "range_key" {
    description = "The table's range key"
    type        = string
    default     = "table_id"
}