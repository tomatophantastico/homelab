## Scope

- home lab serving family needs
- minimal maintenance. maintainer is familiar with linux & docker, but no expert

## Existing Hardware

intel n150 nuc like pc with 16gb of ram, in local lan/wlan network. zigbee adapter is present.
existing nextcloud hosted on hetzner

borther printer scanner combo, which can scan to SMB

## Network

- fritzbox, providing internet access on a 500/50 mbit cable modem
- wireguard allows remote access

## Current Setup

currently, i got a raspberry pi running homeassistant with a rather negelcted configuration, so it makes sense to start from scratch.

Additionally, approx 500gb of photos and videos on a hetzner nextcloud

## Backup and Configuration

- in case of desaster, the homelab should be restorable
- documents and photos/videos have to be backed up
- music and videos do not need backup

Proposal:
a sync to the hetzner nextcloud instance should be sufficient

Additional:
encrypted backup to google drive or s3

## Services

### Document Scan and Access

- provide access to shared family documents
- the scanner needs to upload to smb or ftp

### Home Automatization

mainly zigbee based philips hue and ikea based lights
shutter control via shelly 2pm

### media downloading/serving:

local hosting of an photo/video service basically hosting

video downloading via jellyfin/sonarr/sabnzb
file serving

    simple document share, for example samba
    is an sso an option?

videos are local only.
