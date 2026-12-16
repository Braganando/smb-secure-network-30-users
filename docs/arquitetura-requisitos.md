# Requisitos, Plano IPv4 e Mapa de Portas — Escritório de 30 Estações

## 1. Requisitos de Negócio e Técnicos

- **Perfil da empresa:** PME com 30 estações de trabalho (desktops/notebooks), 1 servidor local (AD/arquivos/aplicação), 1 NAS de backup, 1 NVR, 8 câmeras IP PoE e 3 Access Points corporativos.
- **Conectividade externa:** 2 links de internet (WAN1 Fibra principal + WAN2 secundário) configurados em *failover* automático no firewall.
- **Segmentação obrigatória:** Separação L2/L3 com `802.1Q` entre Gerência (`MGMT`), Corporativo (`CORP`), Servidores (`SRV`), Monitoramento (`CFTV`), Visitantes (`GUEST`) e Acesso Remoto (`VPN`).
- **Segurança (Default-Deny):** Bloqueio padrão entre VLANs, liberando apenas portas estritamente necessárias; `CFTV` sem saída para internet; `GUEST` isolada de qualquer rede privada (RFC 1918).
- **Acesso remoto:** Túnel VPN criptografado via WireGuard com autenticação por chaves para TI e diretoria.
- **Continuidade elétrica:** Rack principal (firewall, switch PoE, NVR, servidor e NAS) protegido por nobreak senoidal puro para 15 a 20 minutos de autonomia.

---

## 2. Plano de Endereçamento IPv4

| VLAN | Nome | Rede / Máscara | Gateway (OPNsense) | Faixa Estática | Faixa DHCP | DNS |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **10** | `MGMT` | `10.10.10.0/24` | `10.10.10.1` | `.2` – `.50` | Desativado | `10.10.10.1` |
| **20** | `CORP` | `10.10.20.0/24` | `10.10.20.1` | `.2` – `.30` | `.50` – `.200` | `10.10.20.1` |
| **30** | `SRV` | `10.10.30.0/24` | `10.10.30.1` | `.2` – `.50` | Desativado | `10.10.30.1` |
| **40** | `CFTV` | `10.10.40.0/24` | `10.10.40.1` | `.2` – `.50` | Desativado | N/A (isolada) |
| **50** | `GUEST` | `10.10.50.0/24` | `10.10.50.1` | N/A | `.50` – `.200` | `1.1.1.1` / `9.9.9.9` |
| **99** | `VPN` | `10.10.99.0/24` | `10.10.99.1` | `.2` – `.30` (peers) | N/A | `10.10.10.1` |

### Reserva de IPs Estáticos Principais

| Hostname | Função | VLAN | IPv4 |
| :--- | :--- | :--- | :--- |
| `fw-opnsense-01` | Firewall de borda / Gateway inter-VLAN | Todas | `10.10.X.1` |
| `sw-core-poe-01` | Switch gerenciável 48p PoE+ (MikroTik CHR no lab) | `10 (MGMT)` | `10.10.10.2` |
| `ap-unifi-01..03` | Access Points Wi-Fi 6 (SSIDs `CORP` e `GUEST`) | `10 (MGMT)` | `10.10.10.11` – `.13` |
| `adm-ti-01` | Estação administrativa de TI | `10 (MGMT)` | `10.10.10.20` |
| `srv-app-01` | Servidor interno (arquivos / autenticação) | `30 (SRV)` | `10.10.30.10` |
| `nas-bkp-01` | Storage NAS de backup | `30 (SRV)` | `10.10.30.20` |
| `nvr-cftv-01` | Gravador NVR das câmeras IP | `40 (CFTV)` | `10.10.40.10` |
| `cam-01..08` | Câmeras IP PoE | `40 (CFTV)` | `10.10.40.21` – `.28` |

---

## 3. Mapa de Portas — Switch Principal (48p Gigabit PoE+ + 4x SFP)

| Portas | Modo | VLAN(s) | PoE | Destino / Função | Controle de Acesso |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `1 – 30` | Access | `20 (CORP)` | Off | 30 estações de trabalho | Port Security / MAC limit + BPDU Guard |
| `31 – 34` | Access | `30 (SRV)` | Off | Servidor, NAS e reserva de rack | MAC estático permitido |
| `35 – 42` | Access | `40 (CFTV)` | On (802.3af) | 8 câmeras IP PoE | Isolamento de porta + sem saída WAN |
| `43` | Access | `40 (CFTV)` | Off | NVR local | MAC estático permitido |
| `44 – 46` | Trunk | `10` (untagged), `20, 50` (tagged) | On (802.3at) | 3 Access Points Wi-Fi | Gerência apenas na VLAN 10 |
| `47` | Access | `10 (MGMT)` | Off | Estação local de TI (manutenção) | Habilitada sob demanda |
| `48` | Trunk | `10, 20, 30, 40, 50` (tagged) | Off | Uplink para Firewall OPNsense | Trunk exclusivo 802.1Q |
| `SFP 1 – 4` | Shutdown | N/A | N/A | Expansão futura / Stack | Portas desativadas por segurança |

---

## 4. Equivalência no Laboratório VirtualBox

Para validar toda a topologia com baixo consumo de RAM (~2 GB), o laboratório reproduz as interfaces críticas da tabela física:

| Interface Virtual | Equipamento no Lab | Modo | VLAN(s) | Equivalente Físico |
| :--- | :--- | :--- | :--- | :--- |
| `em0` (NAT / Bridge) | OPNsense | WAN1 | — | Link de internet principal |
| `em1` (Internal: `intnet-trunk`) | OPNsense | Trunk 802.1Q | `10, 20, 30, 40, 50` | Uplink LAN do firewall |
| `ether1` (Internal: `intnet-trunk`) | MikroTik CHR | Trunk 802.1Q | `10, 20, 30, 40, 50` | Porta `48` do switch |
| `ether2` (Internal: `intnet-mgmt`) | MikroTik CHR | Access | `10 (MGMT)` | Porta `47` (Estação TI) |
| `ether3` (Internal: `intnet-corp`) | MikroTik CHR | Access | `20 (CORP)` | Portas `1–30` (Cliente CORP) |
| `ether4` (Internal: `intnet-srv`) | MikroTik CHR | Access | `30 (SRV)` | Portas `31–34` (Servidor teste) |
| `ether5` (Internal: `intnet-cftv`) | MikroTik CHR | Access | `40 (CFTV)` | Portas `35–43` (Câmera/NVR teste) |
| `ether6` (Internal: `intnet-guest`) | MikroTik CHR | Access | `50 (GUEST)` | SSID `GUEST` (Cliente visitante) |
