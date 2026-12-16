# Relatório Técnico de Validação de Segurança (Red Team & Blue Team)

* **Data da execução:** 16/12/2026
* **Ambiente:** Laboratório Virtualizado (Oracle VM VirtualBox — OPNsense + MikroTik CHR `sw-core-poe-01` + Ubuntu Server + Kali Linux)
* **Objetivo:** Validar o isolamento entre VLANs, a proteção do plano de gerência (`MGMT`), o hardening de Camada 2 e corrigir achados aplicando o princípio do menor privilégio.

---

## 1. Resumo Executivo dos Testes

| Categoria | Teste Executado | VLAN 50 (`GUEST`) | VLAN 20 (`CORP`) | Resultado |
| :--- | :--- | :---: | :---: | :---: |
| **L3 / L4** | Port Scan Nmap (`22,53,80,443,8291`) contra `MGMT` | `filtered` | `filtered` | Aprovado |
| **L3 / L4** | Port Scan Nmap contra `SRV` (`10.10.30.158`) | `filtered` | `80/tcp open` *(pós-mitigação)* | Aprovado |
| **L3 / L4** | Proteção do Gateway local (`10.10.x.1`) | Apenas `53/tcp open` | Apenas `53/tcp open` | Aprovado |
| **L2** | Escuta passiva MNDP / LLDP / CDP (`tcpdump` 65s) | `0 packets captured` | `0 packets captured` | Aprovado |
| **L2** | Tentativa de *VLAN Hopping* (`802.1Q` tag VLAN 10) | `100% packet loss` | `100% packet loss` | Aprovado |
| **Aplicação** | Acesso direto à `MGMT` (HTTPS, SSH, WinBox) | `Connection timed out` | `Connection timed out` | Aprovado |

---

## 2. Evidências — VLAN 50 (`GUEST` — `10.10.50.163`)

### 2.1 Bloqueio Inter-VLAN no Firewall (OPNsense Live View)
As tentativas de varredura a partir de `10.10.50.163` contra `10.10.10.1`, `10.10.10.2`, `10.10.30.158` e portas de gerência do gateway `10.10.50.1` foram descartadas e registradas pela regra **`Bloquear redes RFC1918`**:

![Bloqueio no OPNsense Live View](evidencias/opnsense-live-view-guest-block.png)

### 2.2 Hardening de Camada 2 — Descoberta de Vizinhos (`tcpdump`)

```bash
sudo timeout 65 tcpdump -i eth0 -nn -v '(udp port 5678) or (ether proto 0x88cc) or (ether dst 01:00:0c:cc:cc:cc)'
```

* **Resultado:** `0 packets captured` — nenhum vazamento de MNDP, LLDP ou CDP na porta de acesso.

### 2.3 Tentativa de *VLAN Hopping* (`802.1Q`)

```bash
sudo modprobe 8021q && sudo ip link add link eth0 name eth0.10 type vlan id 10 \
  && sudo ip addr add 10.10.10.99/24 dev eth0.10 && sudo ip link set eth0.10 up
ping -I eth0.10 -c 3 -W 2 10.10.10.1
ping -I eth0.10 -c 3 -W 2 10.10.10.2
sudo ip link del eth0.10
```

* **Resultado:** `100% packet loss` (`Destination Host Unreachable`) em ambos os alvos. A diretiva `frame-types=admit-only-untagged-and-priority-tagged` no MikroTik descartou os quadros marcados com tag VLAN 10.

### 2.4 Acesso Direto ao Plano de Gerência
* **OPNsense HTTPS (`10.10.10.1:443`):** `curl: (28) Connection timed out`
* **OPNsense SSH (`10.10.10.1:22`):** `Connection timed out`
* **MikroTik SSH (`10.10.10.2:22`):** `Connection timed out`
* **MikroTik WinBox (`10.10.10.2:8291`):** `Connection timed out`

---

## 3. Evidências — VLAN 20 (`CORP` — `10.10.20.163`)

* **Hardening L2 (`tcpdump` 65s):** `0 packets captured` (sem vazamento MNDP/LLDP/CDP).
* **Tentativa de *VLAN Hopping* (`eth0.10`):** `100% packet loss` (`Destination Host Unreachable`) contra `10.10.10.1` e `10.10.10.2`.
* **Acesso Direto à `MGMT` (HTTPS, SSH, WinBox):** `Connection timed out` em todos os quatro testes.
* **Proteção do Gateway `10.10.20.1`:** portas `22`, `80`, `443` e `8291` em `filtered`; apenas `53/tcp` (`domain`) em `open`.

---

## 4. Ciclo de Remediação Blue Team (Achado -> Mitigação -> Reteste)

Durante a varredura Nmap inicial na VLAN `CORP` (`10.10.20.163`), foram identificados dois pontos de melhoria de postura de segurança. Ambos foram corrigidos e revalidados no mesmo ciclo.

### Achado 1 — Exposição de SSH (`22/tcp`) da VLAN `SRV` para estações `CORP`
* **Situação inicial:** A regra `CORP -> SRV` permitia tráfego em qualquer porta (`pass in quick on em1_vlan20 inet from (em1_vlan20:network) to (em1_vlan30:network)`). O Nmap retornou `22/tcp open ssh` e `80/tcp open http` em `10.10.30.158`, violando o princípio do menor privilégio.
* **Mitigação aplicada:** Criado o alias `Portas_Web_SRV` (`80`, `443`) no OPNsense e restringida a regra da interface `CORP` apenas ao protocolo `TCP` nessas portas, mantendo a administração SSH restrita à VLAN `MGMT`.

```text
pass in quick on em1_vlan20 inet proto tcp from (em1_vlan20:network) to (em1_vlan30:network) port = http flags S/SA keep state
pass in quick on em1_vlan20 inet proto tcp from (em1_vlan20:network) to (em1_vlan30:network) port = https flags S/SA keep state
```

* **Reteste validado:** No novo scan Nmap a partir de `10.10.20.163`, `10.10.30.158` passou a responder **`22/tcp filtered ssh`** e **`80/tcp open http`**.

### Achado 2 — Vazamento de Hostname via DNS Reverso (PTR)
* **Situação inicial:** Consultas reversas de `10.10.10.1` a partir de VLANs não gerenciais retornavam `Nmap scan report for OPNsense.internal (10.10.10.1)`, revelando a tecnologia do firewall durante reconhecimento passivo.
* **Mitigação aplicada:** Habilitada a opção **Do not register system A/AAAA records** em **Services -> Unbound DNS -> General** no OPNsense.
* **Reteste validado:** O cabeçalho do Nmap passou a exibir apenas **`Nmap scan report for 10.10.10.1`**, eliminando o vazamento do nome do equipamento.

---

## 5. Conclusão

O ambiente demonstrou isolamento consistente entre os domínios de broadcast e roteamento. As tentativas de reconhecimento L2, *VLAN Hopping* e acesso lateral à rede `MGMT` foram bloqueadas de forma silenciosa e auditável, e os dois achados de *Blue Team* identificados durante a auditoria foram mitigados e confirmados por reteste.
