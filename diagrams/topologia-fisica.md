# Topologia Física — Rack 16U, Cabeamento Cat6 e Energia

Documentação física da sala de TI, distribuição elétrica via nobreak senoidal puro, cabeamento estruturado Cat6 (42 pontos horizontais) e organização por unidades (`U`) do rack principal.

---

## 1. Diagrama de Interligação Física e Alimentação

```mermaid
flowchart LR
    subgraph PWR["Infraestrutura Elétrica"]
        REDE["Rede Elétrica 127V/220V<br/>Aterramento Dedicado"]
        UPS["Nobreak Senoidal Puro<br/>2000VA / 1400W (540W carga)"]
        PDU["Régua PDU 8 Tomadas"]
        REDE --> UPS --> PDU
    end

    subgraph RACK["Rack de Piso 16U x 670 mm"]
        ONT1["ONT WAN1 (Fibra)"]
        ONT2["ONT WAN2 (Backup)"]
        FW["Firewall OPNsense<br/>4x 2.5GbE Intel"]
        SW["Switch TP-Link TL-SG3452P<br/>48p Gigabit PoE+ (384W)"]
        PP["2x Patch Panels 24p Cat6<br/>(48 portas totais)"]
        SRV["Servidor Local (srv-app-01)<br/>+ NAS (nas-bkp-01)"]
        NVR["NVR 16 Canais<br/>(nvr-cftv-01)"]
    end

    subgraph CAMPO["Cabeamento Horizontal Cat6 (42 Pontos)"]
        PC["30x Estações de Trabalho<br/>Tomadas RJ45 (VLAN 20)"]
        CAM["8x Câmeras IP PoE 802.3af<br/>(VLAN 40 - 96W)"]
        AP["3x APs UniFi U6+ PoE 802.3at<br/>(VLANs 10/20/50 - 30W)"]
        TI["1x Ponto Estação TI<br/>(VLAN 10)"]
    end

    PDU -. "Energia Protegida" .-> FW
    PDU -. "Energia Protegida" .-> SW
    PDU -. "Energia Protegida" .-> SRV
    PDU -. "Energia Protegida" .-> NVR

    ONT1 -->|"Patch Cord Verde"| FW
    ONT2 -->|"Patch Cord Verde"| FW
    FW == "Trunk 802.1Q (P48)<br/>Patch Cord Vermelho" ==> SW
    SW -->|"P31-P34 (Patch Cinza)"| SRV
    SW -->|"P43 (Patch Amarelo)"| NVR
    SW -->|"Patch Cords 1,5m (Cores por VLAN)"| PP

    PP -->|"30x Lances Cat6 (<= 90m)"| PC
    PP -->|"8x Lances Cat6 + PoE"| CAM
    PP -->|"3x Lances Cat6 + PoE+"| AP
    PP -->|"1x Lance Cat6"| TI
```

---

## 2. Elevação do Rack de Piso (16U x 670 mm)

Distribuição projetada mantendo os ativos mais pesados na base (centro de gravidade), alternância entre patch panels e guias de cabo para fluxo de ar limpo e **4U livres** para dissipação térmica e expansão futura:

| Posição | Altura | Equipamento / Componente | Observação Técnica |
| :---: | :---: | :--- | :--- |
| **Topo** | — | Kit de Ventilação (2x coolers exaustores) | Instalado no teto do rack |
| **16U** | 1U | Patch Panel 1 (24p Cat6) | Portas 1–24 (`CORP`) |
| **15U** | 1U | Guia de Cabos Horizontal 1 | Acomodação dos patch cords superiores |
| **14U** | 1U | Switch Principal `TL-SG3452P` (48p PoE+) | Centralizado entre os dois patch panels |
| **13U** | 1U | Guia de Cabos Horizontal 2 | Acomodação dos patch cords inferiores |
| **12U** | 1U | Patch Panel 2 (24p Cat6) | Portas 25–30 (`CORP`), 35–42 (`CFTV`), 44–46 (`APs`), 47 (`TI`) |
| **11U** | 1U | Bandeja Fixa — ONTs WAN1/WAN2 + Firewall OPNsense | Enlace curto até a porta 48 do switch |
| **10U** | 1U | *Espaço livre* | Dissipação térmica / expansão |
| **09U** | 1U | NVR 16 canais (`nvr-cftv-01`) | Ligado à porta 43 do switch |
| **08U** | 1U | *Espaço livre* | Dissipação térmica / expansão |
| **07U–06U** | 2U | Servidor local (`srv-app-01`) + Storage NAS (`nas-bkp-01`) | Ligados às portas 31–32 do switch |
| **05U** | 1U | *Espaço livre* | Dissipação térmica |
| **04U** | 1U | Régua PDU 8 tomadas (com disjuntor) | Alimentada diretamente pelo nobreak |
| **03U** | 1U | *Espaço livre* | Expansão futura |
| **02U–01U** | 2U | Nobreak Senoidal Puro 2000VA / 1400W | Base do rack + cabo USB para shutdown gracioso |

---

## 3. Padrão de Cores, Conectorização e Identificação

- **Pinagem uniforme:** Padrão **T568A** em 100% dos Patch Panels e Keystone Jacks (evitando divergências em campo).
- **Identificação (referência ANSI/TIA-606):** Etiquetas termoencolhíveis nas duas pontas no formato `PP1-01 <-> SALA-P01`.
- **Padronização de cores dos Patch Cords no rack:**

| Cor do Patch Cord | Função / VLAN |
| :--- | :--- |
| **Verde** | Links de operadora (`WAN1` e `WAN2` -> Firewall) |
| **Vermelho** | Uplink Trunk `802.1Q` e portas de gerência (`VLAN 10 - MGMT`) |
| **Azul** | Estações de trabalho e Wi-Fi corporativo (`VLAN 20 - CORP`) |
| **Cinza** | Servidor local e NAS (`VLAN 30 - SRV`) |
| **Amarelo** | Câmeras IP PoE e NVR (`VLAN 40 - CFTV`) |
