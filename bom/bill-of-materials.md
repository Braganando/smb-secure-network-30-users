# Bill of Materials (BoM) e Dimensionamento Técnico

Lista de equipamentos, infraestrutura passiva e justificativas de engenharia para atender o escritório de 30 estações, 1 servidor local, 1 NAS, 1 NVR, 8 câmeras IP PoE e 3 Access Points.

---

## 1. Lista de Equipamentos e Materiais

| Item | Categoria | Modelo de Referência | Qtd | Especificação-Chave | Justificativa Técnica |
| :--- | :--- | :--- | :---: | :--- | :--- |
| 1 | Firewall de Borda | Appliance x86 Industrial (Intel N100, 8GB RAM, 128GB NVMe, 4x Intel i226-V 2.5GbE) | 1 | 4 portas Intel 2.5GbE, suporte a OPNsense/pfSense | Placas Intel têm estabilidade nativa no FreeBSD; 4 portas permitem WAN1 + WAN2 (failover), Trunk LAN 802.1Q e porta de contingência; hardware dedicado evita gargalo em WireGuard e inspeção de pacotes. |
| 2 | Switch Principal | TP-Link JetStream TL-SG3452P | 1 | 48p Gigabit PoE+ (384W budget) + 4x SFP, L2+ | Atende todas as 47 portas mapeadas com folga, oferece VLAN 802.1Q, Port Security, BPDU Guard, ACLs, SNMP e 384W de PoE+ (usando ~33% da capacidade). |
| 3 | Access Points | Ubiquiti UniFi U6+ (Wi-Fi 6) | 3 | Dual-Band AX3000, PoE (802.3af/at), Multi-SSID | Permite mapear múltiplos SSIDs em VLANs separadas (`CORP` na VLAN 20 e `GUEST` na VLAN 50 com isolamento de clientes) mantendo gerência restrita à VLAN 10. |
| 4 | Nobreak (UPS) | Senoidal Puro 2000VA / 1400W (ex: APC Smart-UPS ou Intelbras SNB 2000VA Senoidal) | 1 | Onda senoidal pura, USB/SNMP para shutdown | Fontes com PFC Ativo (servidor, NAS, switch PoE) exigem onda senoidal pura; 1400W reais mantêm ~39% de carga garantindo 15–20 min de autonomia e desligamento gracioso. |
| 5 | Cabeamento Horizontal | Furukawa Sohoplus Cat6 U/UTP 23AWG (Caixa 305 m) | 4 | 100% cobre, 250 MHz, certificação ANSI/TIA-568.2-D | Cabo 100% cobre (nunca CCA) evita queda de tensão no PoE das câmeras e APs e suporta 1 Gbps em até 100 m (e 10 Gbps em enlaces curtos). |
| 6 | Patch Panel | Patch Panel 24 portas Cat6 1U (Furukawa / CommScope) | 2 | 48 portas totais, padrão T568A/B | Dividir em 2x 24p com guias de cabo facilita manutenção, identificação das VLANs e organização do fluxo de ar no rack. |
| 7 | Patch Cords (Rack) | Patch Cord Cat6 Certificado 1,5 m (cores por VLAN) | 48 | Cabo flexível multifilar 100% cobre | Padronização visual por função (ex: azul CORP, vermelho MGMT, amarelo CFTV, cinza SRV) reduz erro humano em manutenção. |
| 8 | Patch Cords (Pontos) | Patch Cord Cat6 Certificado 2,5 m | 34 | 30 estações + 3 APs + 1 estação TI | Garante conectorização certificada da tomada RJ45 de parede até o equipamento final. |
| 9 | Conectorização | Keystone Jack RJ45 Cat6 + Espelho/Tomada | 42 | Padrão T568A (ou T568B uniforme) | Terminação fixa dos 42 pontos horizontais conforme norma de cabeamento estruturado. |
| 10 | Rack e Organização | Rack de Piso 16U x 670 mm + 2x Guias de Cabo 1U + Régua PDU 8 tomadas + Kit Ventilação | 1 | Porta com chave, laterais removíveis, aterramento | Profundidade de 670 mm acomoda servidor, NAS e nobreak; 16U absorve ativos + passivos deixando 4U livres para dissipação térmica e expansão. |

---

## 2. Cálculos de Dimensionamento

### 2.1. Cálculo de PoE Budget (Switch)

| Dispositivo PoE | Padrão | Consumo Conservador (W) | Quantidade | Subtotal (W) |
| :--- | :--- | :---: | :---: | :---: |
| Câmeras IP PoE (IR noturno ativo) | 802.3af | 12 W | 8 | 96 W |
| Access Points UniFi U6+ | 802.3af/at | 10 W | 3 | 30 W |
| **Carga PoE Total Estimada** | — | — | **11** | **126 W** |

- **Carga com margem de expansão (30%):** `126 W × 1,30 = 163,8 W`
- **Capacidade do TL-SG3452P:** `384 W`
- **Taxa de utilização real:** `126 / 384 = 32,8%` (folga segura para futuras câmeras, APs ou telefonia VoIP).

---

### 2.2. Dimensionamento Elétrico do Nobreak (Rack Principal)

Considera apenas os ativos críticos do rack (as 30 estações utilizam proteção elétrica local):

| Equipamento no Rack | Consumo Estimado (W) |
| :--- | :---: |
| 2x ONTs / Modems das operadoras (WAN1 + WAN2) | 30 W |
| 1x Firewall OPNsense (Appliance x86) | 25 W |
| 1x Switch 48p PoE+ (chassis ~50 W + carga PoE 126 W) | 176 W |
| 1x Servidor local (`srv-app-01`) | 180 W |
| 1x Storage NAS (`nas-bkp-01`) | 60 W |
| 1x NVR 16 canais (`nvr-cftv-01`) | 45 W |
| Kit ventilação do rack | 24 W |
| **Potência Ativa Total** | **540 W** |

- **Margem de segurança (25%):** `540 W × 1,25 = 675 W`
- **Potência aparente mínima (FP = 0,70):** `675 / 0,70 ≈ 965 VA`
- **Modelo selecionado:** **2000VA / 1400W Senoidal Puro** (`540 / 1400 = 38,6%` de carga). Operar abaixo de 40% de carga garante **15 a 20 minutos de autonomia** e preserva a vida útil das baterias, com integração USB/NUT para desligamento automático seguro do servidor e NAS.

---

### 2.3. Estimativa de Cabeamento Estruturado Cat6

- **Pontos horizontais:** `30 (CORP) + 8 (CFTV) + 3 (APs) + 1 (TI) = 42 pontos`
  *(Servidor, NAS, NVR e Firewall ficam no rack, ligados por patch cords.)*
- **Comprimento médio por lance:** `25 m` (incluindo trajeto de eletrocalha, descidas e folga de 3 m nas pontas; sempre abaixo do limite de 90 m de link permanente da TIA-568).
- **Metragem base:** `42 × 25 m = 1.050 m`
- **Margem técnica (15%):** `1.050 × 1,15 = 1.207,5 m`
- **Caixas necessárias (305 m cada):** `1.207,5 / 305 = 3,96` -> **4 caixas (1.220 m totais)**.
