# Regras de Firewall e Hardening — OPNsense (`fw-opnsense-01`)

Documentação sanitizada das regras ativas coletadas via `pfctl -sr` após o ciclo de validação *Red/Blue Team* em 16/12/2026. Nenhuma credencial, chave privada ou certificado do `config.xml` é exposto neste arquivo.

## Aliases Utilizados

| Alias | Tipo | Conteúdo | Finalidade |
| :--- | :--- | :--- | :--- |
| `RFC1918` | Network(s) | `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16` | Bloqueio explícito de tráfego lateral inter-VLAN com log |
| `Portas_Web_SRV` | Port(s) | `80`, `443` | Restrição de menor privilégio da `CORP` para `SRV` |

## Proteções Globais e WAN (`em0`)

Política *default-deny* na entrada, proteção contra força bruta (`sshlockout`) e bloqueio de redes privadas/bogons na interface WAN:

```text
block drop in log inet all label "02f4bab031b57d1e30553ce08e0ec131"
block drop in log quick proto tcp from <sshlockout> to (self) port = ssh label "8b59cf89872747f657c42f9e93dd52e0"
block drop in log quick proto tcp from <sshlockout> to (self) port = https label "27ad7dee30c19305dc0187bf0e87cd4e"
block drop in log quick on em0 inet from <bogons> to any label "b7cd97a164650b538506fb551a0369e7"
block drop in log quick on em0 inet from 10.0.0.0/8 to any label "3d399f8f89b68d684701badb48eab085"
block drop in log quick on em0 inet from 172.16.0.0/12 to any label "3d399f8f89b68d684701badb48eab085"
block drop in log quick on em0 inet from 192.168.0.0/16 to any label "3d399f8f89b68d684701badb48eab085"
```

## Regras por VLAN (Pós-Remediação Blue Team)

### VLAN 10 — `MGMT` (`em1_vlan10` / `10.10.10.0/24`)
Plano exclusivo de administração. O serviço SSH foi habilitado temporariamente apenas para coleta do `pfctl` e desabilitado em seguida.

```text
pass in log quick on em1_vlan10 proto tcp from any to (self) port = https flags S/SA keep state label "3345e04986bd5750d23b77cbbb21271f"
pass in quick on em1_vlan10 inet from (em1_vlan10:network) to any flags S/SA keep state label "6f7b1192-3fa1-49dc-bba2-9baa2bbeb018"
```

### VLAN 20 — `CORP` (`em1_vlan20` / `10.10.20.0/24`)
Libera DNS/NTP ao gateway local, restringe o acesso à `SRV` apenas às portas `80/tcp` e `443/tcp` (alias `Portas_Web_SRV`, bloqueando `22/tcp`), bloqueia demais redes `<RFC1918>` com log e permite saída para Internet.

```text
pass in quick on em1_vlan20 inet proto tcp from (em1_vlan20:network) to (em1_vlan20) port = domain flags S/SA keep state label "2efa76b4-8651-486b-9afa-6190a02b64ae"
pass in quick on em1_vlan20 inet proto udp from (em1_vlan20:network) to (em1_vlan20) port = domain keep state label "2efa76b4-8651-486b-9afa-6190a02b64ae"
pass in quick on em1_vlan20 inet proto udp from (em1_vlan20:network) to (em1_vlan20) port = ntp keep state label "59073c22-815e-4209-88dd-2783567d7224"
pass in quick on em1_vlan20 inet proto tcp from (em1_vlan20:network) to (em1_vlan30:network) port = http flags S/SA keep state label "e5bcfcd3-bd2f-4c8b-9498-833741080852"
pass in quick on em1_vlan20 inet proto tcp from (em1_vlan20:network) to (em1_vlan30:network) port = https flags S/SA keep state label "e5bcfcd3-bd2f-4c8b-9498-833741080852"
block drop in log quick on em1_vlan20 inet from (em1_vlan20:network) to <RFC1918> label "a64145d6-daf5-447c-b8b7-212d01cf3601"
pass in quick on em1_vlan20 inet from (em1_vlan20:network) to any flags S/SA keep state label "5a09ca82-bb5b-4382-938d-ffaf0dfdfbe7"
```

### VLAN 30 — `SRV` (`em1_vlan30` / `10.10.30.0/24`)
Libera DNS/NTP ao gateway local, bloqueia comunicação lateral `<RFC1918>` com log e restringe a saída externa exclusivamente a `HTTP/HTTPS` (`80/443`) para repositórios e atualizações.

```text
pass in quick on em1_vlan30 inet proto tcp from (em1_vlan30:network) to (em1_vlan30) port = domain flags S/SA keep state label "bb950940-186d-439e-b567-e9aa63682a4c"
pass in quick on em1_vlan30 inet proto udp from (em1_vlan30:network) to (em1_vlan30) port = domain keep state label "bb950940-186d-439e-b567-e9aa63682a4c"
pass in quick on em1_vlan30 inet proto udp from (em1_vlan30:network) to (em1_vlan30) port = ntp keep state label "1811f3c1-5211-4f4b-a199-169622164bab"
block drop in log quick on em1_vlan30 inet from (em1_vlan30:network) to <RFC1918> label "d8d00ad5-7860-4698-a1dd-aa35d69c61cd"
pass in quick on em1_vlan30 inet proto tcp from (em1_vlan30:network) to any port = https flags S/SA keep state label "29ac2302-62f9-4496-bd76-99e2ee997359"
pass in quick on em1_vlan30 inet proto tcp from (em1_vlan30:network) to any port = http flags S/SA keep state label "bc88a41e-328b-4a95-804c-5d040345b60b"
```

### VLAN 40 — `CFTV` (`em1_vlan40` / `10.10.40.0/24`)
Isolamento total: libera apenas sincronização de relógio (`NTP 123/udp`) com o gateway e descarta todo o restante com log (sem acesso inter-VLAN e sem Internet).

```text
pass in quick on em1_vlan40 inet proto udp from (em1_vlan40:network) to (em1_vlan40) port = ntp keep state label "8b383ee7-9046-433d-b0fd-ac2c64345775"
block drop in log quick on em1_vlan40 inet from (em1_vlan40:network) to any label "b611728e-5784-4f39-82d6-402c958197a0"
```

### VLAN 50 — `GUEST` (`em1_vlan50` / `10.10.50.0/24`)
Isolamento de visitantes: libera apenas DNS ao gateway, bloqueia toda a faixa `<RFC1918>` com log no *Live View* e permite saída apenas para Internet.

```text
pass in quick on em1_vlan50 inet proto tcp from (em1_vlan50:network) to (em1_vlan50) port = domain flags S/SA keep state label "391b55f6-365e-4b3a-b300-e4df40121780"
pass in quick on em1_vlan50 inet proto udp from (em1_vlan50:network) to (em1_vlan50) port = domain keep state label "391b55f6-365e-4b3a-b300-e4df40121780"
block drop in log quick on em1_vlan50 inet from (em1_vlan50:network) to <RFC1918> label "8d76e8d3-3a85-41c1-b6a5-418c1bb6f891"
pass in quick on em1_vlan50 inet from (em1_vlan50:network) to any flags S/SA keep state label "788bda71-4456-4e8a-b0d7-aab01aca179d"
```

## Hardening Adicional de Serviços

- **Unbound DNS:** opção *Do not register system A/AAAA records* habilitada em **Services -> Unbound DNS -> General**, eliminando o vazamento do registro PTR (`OPNsense.internal`) para VLANs não gerenciais.
- **Secure Shell (SSH):** mantido desabilitado em **System -> Settings -> Administration** durante operação normal.
