# Changelog

All notable changes to the reel-vex Helm chart, newest first. Changes to reel-vex itself are in [its own changelog](https://github.com/getreeldev/reel-vex/blob/main/CHANGELOG.md).

## 0.1.0

The first chart for running your own VEX hub. Installs reel-vex v0.15.0.

- **The hub and its database in one install.** A PostgreSQL 16 is included; you can use your own instead.
- **Smaller installs.** `feeds.disabled` leaves feeds out. Without Ubuntu's OpenVEX feed, 100 GB of storage is enough instead of 600 GB.
