# Projeto de Rede Corporativa Segura — Escritório de 30 Estações

Arquitetura completa, dimensionamento físico (Bill of Materials) e laboratório funcional de uma rede corporativa segmentada para uma PME com 30 estações de trabalho, servidores locais, 8 câmeras IP PoE e 3 Access Points corporativos.

## Objetivo do Projeto

Demonstrar, em ambiente virtualizado realista (**VirtualBox** com **OPNsense** e **MikroTik CHR**), o ciclo completo de engenharia de redes e segurança de perímetro:

- Levantamento de requisitos e plano de endereçamento IPv4;
- Dimensionamento de hardware (BoM) com cálculo de *PoE budget*, nobreak e cabeamento Cat6;
- Topologias física e lógica documentadas;
- Segmentação L2/L3 via VLANs `802.1Q` (*Router-on-a-Stick*);
- Firewall *stateful* com política *default-deny* inter-VLAN, VPN WireGuard e controle de acesso;
- Validação prática de isolamento (*Red Team* / *Blue Team*) com evidências reais de testes (`nmap`, `tcpdump`, tentativa de *VLAN Hopping* e logs).

## Plano de Segmentação (VLANs)

| VLAN | Nome | Sub-rede | Gateway | Política Principal |
| :--- | :--- | :--- | :--- | :--- |
| 10 | `MGMT` | `10.10.10.0/24` | `10.10.10.1` | Gerência de ativos restrita à TI e VPN |
| 20 | `CORP` | `10.10.20.0/24` | `10.10.20.1` | Estações e Wi-Fi corporativo; acesso à `SRV` restrito a HTTP/HTTPS (`80/443`) |
| 30 | `SRV` | `10.10.30.0/24` | `10.10.30.1` | Servidores e NAS; saída externa controlada (`80/443`) e bloqueio RFC 1918 |
| 40 | `CFTV` | `10.10.40.0/24` | `10.10.40.1` | Câmeras PoE e NVR; apenas NTP ao gateway, sem internet e isolada |
| 50 | `GUEST` | `10.10.50.0/24` | `10.10.50.1` | Apenas internet e DNS ao gateway; bloqueio RFC 1918 com log |
| 99 | `VPN` | `10.10.99.0/24` | `10.10.99.1` | Acesso remoto criptografado via WireGuard |

## Controles de Hardening Validados

- **Camada 2 (MikroTik `sw-core-poe-01`):** `vlan-filtering=yes`, trunk `ether1` em `admit-only-vlan-tagged`, portas de acesso em `admit-only-untagged-and-priority-tagged`, *Neighbor Discovery* restrito à `MGMT` e serviços inseguros desabilitados (`telnet`, `ftp`, `www`, `api`, `api-ssl`, `mac-server`, `mac-ping`).
- **Camada 3 e Serviços (OPNsense):** bloqueio explícito `<RFC1918>` com registro no *Live View*, restrição `CORP -> SRV` às portas `80/443` via alias `Portas_Web_SRV`, mitigação de vazamento de DNS reverso (PTR) no Unbound DNS e SSH desabilitado em operação normal.

## Estrutura do Repositório

- [`docs/arquitetura-requisitos.md`](docs/arquitetura-requisitos.md) — requisitos do escritório, plano IPv4 e mapa de portas do switch.
- [`diagrams/`](diagrams/) — diagramas das topologias física (`topologia-fisica.md`) e lógica (`topologia-logica.md`).
- [`bom/`](bom/) — Bill of Materials (`bill-of-materials.csv` e `bill-of-materials.md`) com cálculos de PoE, nobreak e cabeamento.
- [`configs/mikrotik/sw-core-poe-01.rsc`](configs/mikrotik/sw-core-poe-01.rsc) — export sanitizado de switching, VLANs `802.1Q` e hardening L2.
- [`configs/opnsense/regras-firewall.md`](configs/opnsense/regras-firewall.md) — regras `pfctl` sanitizadas, aliases e hardening do firewall.
- [`tests/evidences/relatorio-validacao.md`](tests/evidences/relatorio-validacao.md) — relatório técnico de validação *Red/Blue Team*, ciclo de remediação e captura do *Live View* (`opnsense-live-view-guest-block.png`).

## Status dos Entregáveis

- [x] Estrutura base do repositório
- [x] Requisitos, plano IPv4 e mapa de portas (`docs/`)
- [x] Bill of Materials e cálculos técnicos (`bom/`)
- [x] Diagramas de topologia física e lógica (`diagrams/`)
- [x] Laboratório OPNsense + MikroTik CHR configurado e endurecido (`configs/`)
- [x] Matriz de validação e evidências de segurança (`tests/evidences/`)

