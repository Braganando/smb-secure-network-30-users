# Projeto de Rede Corporativa Segura — Escritório de 30 Estações

Arquitetura completa, dimensionamento físico (Bill of Materials) e laboratório funcional de uma rede corporativa segmentada para uma PME com 30 estações de trabalho, servidores locais, 8 câmeras IP PoE e 3 Access Points corporativos.

## Objetivo do Projeto

Demonstrar, em ambiente virtualizado realista (**VirtualBox** com **OPNsense** e **MikroTik CHR**), o ciclo completo de engenharia de redes e segurança de perímetro:

- Levantamento de requisitos e plano de endereçamento IPv4;
- Dimensionamento de hardware (BoM) com cálculo de *PoE budget*, nobreak e cabeamento Cat6;
- Topologias física e lógica documentadas;
- Segmentação L2/L3 via VLANs `802.1Q` (*Router-on-a-Stick*);
- Firewall *stateful* com política *default-deny* inter-VLAN, VPN WireGuard e controle de acesso;
- Validação prática de isolamento com evidências reais de testes (`ping`, `nmap` e logs).

## Plano de Segmentação (VLANs)

| VLAN | Nome | Sub-rede | Gateway | Política Principal |
| :--- | :--- | :--- | :--- | :--- |
| 10 | `MGMT` | `10.10.10.0/24` | `10.10.10.1` | Gerência de ativos restrita à TI e VPN |
| 20 | `CORP` | `10.10.20.0/24` | `10.10.20.1` | Estações e Wi-Fi corporativo; acesso mínimo a `SRV` |
| 30 | `SRV` | `10.10.30.0/24` | `10.10.30.1` | Servidores e NAS; saída controlada |
| 40 | `CFTV` | `10.10.40.0/24` | `10.10.40.1` | Câmeras PoE e NVR; sem internet e isolada |
| 50 | `GUEST` | `10.10.50.0/24` | `10.10.50.1` | Apenas internet (HTTP/HTTPS/DNS); bloqueio RFC 1918 |
| 99 | `VPN` | `10.10.99.0/24` | `10.10.99.1` | Acesso remoto criptografado via WireGuard |

## Estrutura do Repositório

- `docs/` — requisitos do escritório, plano IPv4 e mapa de portas do switch.
- `diagrams/` — diagramas das topologias física e lógica.
- `bom/` — Bill of Materials (CSV e Markdown) com cálculos de PoE, nobreak e cabeamento.
- `configs/opnsense/` — configuração sanitizada e documentação de regras do firewall e VPN.
- `configs/mikrotik/` — script `.rsc` de switching, VLANs 802.1Q e controle de acesso.
- `tests/evidences/` — matriz de testes e evidências de bloqueio entre VLANs.

## Status dos Entregáveis

- [x] Estrutura base do repositório
- [ ] Requisitos, plano IPv4 e mapa de portas (`docs/`)
- [ ] Bill of Materials e cálculos técnicos (`bom/`)
- [ ] Diagramas de topologia física e lógica (`diagrams/`)
- [ ] Laboratório OPNsense + MikroTik CHR configurado (`configs/`)
- [ ] Matriz de validação e evidências de segurança (`tests/evidences/`)
