output "public_zone_nameservers" {
  description = "The nameservers for the public DNS zone. Add these to your domain registrar."
  value       = google_dns_managed_zone.public_zone.name_servers
}
