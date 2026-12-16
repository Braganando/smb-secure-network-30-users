# 2026-12-16 18:32:01 by RouterOS 7.12.1
# software id =
#
/interface bridge
add name=br-switch vlan-filtering=yes
/interface vlan
add interface=br-switch name=vlan10-mgmt vlan-id=10
/interface list
add name=MGMT
/interface wireless security-profiles
set [ find default=yes ] supplicant-identity=MikroTik
/interface bridge port
add bridge=br-switch frame-types=admit-only-vlan-tagged interface=ether1
add bridge=br-switch frame-types=admit-only-untagged-and-priority-tagged interface=ether2 pvid=10
add bridge=br-switch frame-types=admit-only-untagged-and-priority-tagged interface=ether3 pvid=20
add bridge=br-switch frame-types=admit-only-untagged-and-priority-tagged interface=ether4 pvid=30
add bridge=br-switch frame-types=admit-only-untagged-and-priority-tagged interface=ether5 pvid=40
add bridge=br-switch frame-types=admit-only-untagged-and-priority-tagged interface=ether6 pvid=50
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/interface bridge vlan
add bridge=br-switch tagged=br-switch,ether1 untagged=ether2 vlan-ids=10
add bridge=br-switch tagged=ether1 untagged=ether3 vlan-ids=20
add bridge=br-switch tagged=ether1 untagged=ether4 vlan-ids=30
add bridge=br-switch tagged=ether1 untagged=ether5 vlan-ids=40
add bridge=br-switch tagged=ether1 untagged=ether6 vlan-ids=50
/interface list member
add interface=vlan10-mgmt list=MGMT
/ip address
add address=10.10.10.2/24 interface=vlan10-mgmt network=10.10.10.0
/ip route
add dst-address=0.0.0.0/0 gateway=10.10.10.1
/ip service
set telnet disabled=yes
set ftp disabled=yes
set www disabled=yes
set ssh address=10.10.10.0/24
set api disabled=yes
set winbox address=10.10.10.0/24
set api-ssl disabled=yes
/system identity
set name=sw-core-poe-01
/system note
set show-at-login=no
/tool mac-server
set allowed-interface-list=none
/tool mac-server mac-winbox
set allowed-interface-list=MGMT
/tool mac-server ping
set enabled=no
