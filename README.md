# Laboratório de Segmentação Multi-VLAN e Hardening (OPNsense + MikroTik)

Projeto prático de arquitetura, segmentação em Camadas 2 e 3, hardening de dispositivos de rede e validação ofensiva/defensiva (*Purple Team*) em ambiente virtualizado no **Oracle VM VirtualBox**.

## Arquitetura do Ambiente

| Componente | Função | Interface / Endereço |
| :--- | :--- | :--- |
| **OPNsense (`fw-opnsense-01`)** | Firewall de borda, roteamento Inter-VLAN, DHCP e Unbound DNS | Trunk `802.1Q` (`em1`) / GW `10.10.x.1/24` |
| **MikroTik CHR (`sw-core-poe-01`)** | Switch Core L2 com `vlan-filtering=yes` | `10.10.10.2/24` (`vlan10-mgmt`) |
| **Ubuntu Server** | Servidor de aplicação na VLAN `SRV` | `10.10.30.158/24` |
| **Kali Linux** | Estação de testes ofensivos (alternando entre `GUEST` e `CORP`) | `10.10.50.163` / `10.10.20.163` |

## Matriz de VLANs e Políticas L3

| VLAN | Nome | Sub-rede | Política de Firewall (OPNsense) |
| :---: | :--- | :--- | :--- |
| **10** | `MGMT` | `10.10.10.0/24` | Plano de gerência exclusivo (acesso administrativo ao OPNsense e MikroTik). |
| **20** | `CORP` | `10.10.20.0/24` | DNS/NTP ao gateway; acesso à `SRV` restrito a **HTTP/HTTPS (`80/443`)**; bloqueio `<RFC1918>` com log; saída para Internet. |
| **30** | `SRV` | `10.10.30.0/24` | DNS/NTP ao gateway; bloqueio `<RFC1918>` com log; saída externa restrita a `80/443` para atualizações. |
| **40** | `CFTV` | `10.10.40.0/24` | Isolamento total: libera apenas `NTP (123/udp)` ao gateway e bloqueia todo o restante (`block drop ... to any`). |
| **50** | `GUEST` | `10.10.50.0/24` | Isolamento de visitantes: libera apenas DNS ao gateway, bloqueia `<RFC1918>` com log e libera apenas Internet. |

## Controles de Hardening Aplicados

* **Camada 2 (MikroTik `sw-core-poe-01`):**
  * `vlan-filtering=yes` ativo na bridge `br-switch`.
  * Porta trunk (`ether1`) configurada como `admit-only-vlan-tagged`; portas de acesso (`ether2`–`ether6`) em `admit-only-untagged-and-priority-tagged`.
  * *Neighbor Discovery* (MNDP/LLDP/CDP) restrito exclusivamente à interface list `MGMT`.
  * Serviços inseguros desabilitados (`telnet`, `ftp`, `www`, `api`, `api-ssl`, `mac-server`, `mac-ping`); `ssh` e `winbox` restritos à sub-rede `10.10.10.0/24`.
* **Camada 3 e Serviços (OPNsense):**
  * Bloqueio explícito de tráfego inter-VLAN (`<RFC1918>`) com registro em log (*Live View*).
  * Princípio do menor privilégio aplicado entre `CORP` e `SRV` (apenas portas `80/tcp` e `443/tcp`).
  * Mitigação de vazamento de DNS reverso (PTR) no Unbound DNS (*Do not register system A/AAAA records*).
  * Acesso SSH ao firewall mantido desabilitado em operação normal.

## Documentação e Evidências

* **[Relatório Técnico de Validação (`docs/relatorio-validacao.md`)](docs/relatorio-validacao.md)**
* **[Configuração Sanitizada do Switch Core (`configs/sw-core-poe-01.rsc`)](configs/sw-core-poe-01.rsc)**
* **[Evidência de Bloqueio no OPNsense Live View (`docs/evidencias/opnsense-live-view-guest-block.png`)](docs/evidencias/opnsense-live-view-guest-block.png)**
