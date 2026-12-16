# Topologia Lógica — Rede Segura para 30 Estações

Diagrama lógico em arquitetura **Router-on-a-Stick** com segmentação `802.1Q`, failover de WAN, acesso remoto via WireGuard e política *default-deny* entre VLANs.

```mermaid
flowchart TB
    subgraph EXT["Conectividade Externa"]
        WAN1["WAN1 - Fibra Principal"]
        WAN2["WAN2 - Link Backup Failover"]
        REMOTE["TI / Diretoria Remota<br/>VPN WireGuard (10.10.99.0/24)"]
    end

    FW["Firewall OPNsense (fw-opnsense-01)<br/>Gateway Inter-VLAN: 10.10.X.1<br/>NAT / DHCP / Stateful Firewall / WireGuard"]

    SW["Switch Gerenciável L2+ PoE+ (sw-core-poe-01)<br/>Lab: MikroTik CHR (10.10.10.2)"]

    WAN1 --> FW
    WAN2 -. "Failover Automático" .-> FW
    REMOTE == "Túnel Criptografado UDP/51820" ==> FW
    FW == "Trunk 802.1Q (em1 <-> ether1)<br/>VLANs Tagged: 10, 20, 30, 40, 50" ==> SW

    subgraph VLANS["Segmentação L2 / L3"]
        V10["VLAN 10 - MGMT<br/>10.10.10.0/24<br/>Switch, APs (gerência), Estação TI"]
        V20["VLAN 20 - CORP<br/>10.10.20.0/24<br/>30 Estações + SSID CORP"]
        V30["VLAN 30 - SRV<br/>10.10.30.0/24<br/>srv-app-01 (.10) + nas-bkp-01 (.20)"]
        V40["VLAN 40 - CFTV<br/>10.10.40.0/24<br/>nvr-cftv-01 (.10) + 8 Câmeras PoE"]
        V50["VLAN 50 - GUEST<br/>10.10.50.0/24<br/>SSID GUEST (Isolado)"]
    end

    SW -->|"Access P47 / Trunk APs (Untagged 10)"| V10
    SW -->|"Access P1-P30 / Trunk APs (Tagged 20)"| V20
    SW -->|"Access P31-P34"| V30
    SW -->|"Access P35-P43 (PoE 802.3af)"| V40
    SW -->|"Trunk APs (Tagged 50)"| V50
```

---

## Matriz Resumida de Fluxo Inter-VLAN (Default-Deny)

| Origem \ Destino | `MGMT (10)` | `CORP (20)` | `SRV (30)` | `CFTV (40)` | `GUEST (50)` | `Internet (WAN)` |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`MGMT (10)`** | Permitido | Permitido | Permitido | Permitido | Permitido | Restrito (Updates/NTP) |
| **`CORP (20)`** | Bloqueado | Permitido | Portas específicas (DNS/SMB/App) | Bloqueado | Bloqueado | Permitido (Web/Apps) |
| **`SRV (30)`** | Bloqueado | Apenas respostas (*stateful*) | Permitido | Bloqueado | Bloqueado | Restrito (Repos/Updates) |
| **`CFTV (40)`** | Bloqueado | Bloqueado | Bloqueado | Permitido | Bloqueado | **Bloqueado** |
| **`GUEST (50)`** | Bloqueado | Bloqueado | Bloqueado | Bloqueado | Isolamento de clientes | Apenas HTTP/HTTPS/DNS |
| **`VPN (99)`** | Permitido (TI) | Bloqueado | Permitido (TI/Diretoria) | Permitido (Visualização NVR) | Bloqueado | Split-tunnel / Opcional |
