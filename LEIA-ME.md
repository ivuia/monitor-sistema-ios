# Monitor do sistema para iOS

App com widget para iPhone e iPad (iOS 17 ou mais novo). Mostra:

| Dado | O que é |
|---|---|
| Temperatura | Nível térmico do iOS: Normal, Morno, Quente ou Crítico |
| CPU | Uso total do aparelho, medido durante 1 segundo |
| Memória | Apps + sistema + memória comprimida, sem o cache |
| Bateria | Nível e se está na tomada |
| Disco | Espaço ocupado e total |

Tamanhos: pequeno, médio e grande na Tela de Início; circular, retangular e em linha na Tela Bloqueada.

## Ajustes

A aba **Ajustes** do app vale para o app e para o widget. O widget recebe as mudanças quando você sai do app.

- **Tema:** automático, claro ou escuro, e 6 cores.
- **O que aparece:** ligue, desligue e arraste para mudar a ordem.
- **Detalhes:** tamanhos em GB, hora da leitura e botão ↻.
- **Avançado:** intervalos de atualização, tela sempre ligada, limites das cores de aviso e restaurar o padrão.

O app passa os ajustes ao widget por um App Group. Se a assinatura não liberar esse grupo, a aba mostra um aviso e o widget fica com os ajustes padrão.

## Limites do iOS

- **Sem graus.** O iOS só informa aos apps os 4 níveis acima.
- **O widget não é ao vivo.** Ele pede uma leitura nova a cada 20 minutos (dá para mudar), e o iOS decide quando atender.
  O botão ↻ do widget mede na hora. Com o app aberto, a medição se repete a cada 2 segundos.

## Compilar

**Sem Mac (GitHub Actions):** envie esta pasta como a raiz de um repositório, na branch `main`.
O fluxo "Gerar IPA" roda sozinho. Baixe `MonitorSistema` na página da execução, em *Artifacts*, e descompacte: dentro está o `MonitorSistema.ipa`.

**Com Mac:** instale o Xcode e rode `brew install xcodegen && xcodegen generate`.
Abra o `MonitorSistema.xcodeproj`, escolha seu time em *Signing & Capabilities* nos dois alvos e troque `com.example.monitorsistema` por um identificador seu, também no App Group (`project.yml` e `AppSettings.swift`). Depois, rode no iPhone.

**Testar:** o fluxo "Testar" percorre as telas no simulador e guarda as imagens. Ele só roda quando você pede, na aba *Actions*.

## Instalar pelo Windows

O IPA precisa ser assinado com seu Apple ID. O [AltStore Classic](https://faq.altstore.io) faz isso e renova o app sozinho pelo Wi-Fi. O [Sideloadly](https://sideloadly.io) também assina e instala pelo cabo.

- Mantenha a opção de extensões (PlugIns) ligada: o widget é uma delas.
- Com Apple ID gratuito, o app vale 7 dias. Depois disso, instale de novo.
- No iPhone, ative o Modo de Desenvolvedor e confie no seu perfil em Ajustes > Geral > VPN e Gerenciamento de Dispositivo.

Abra o app uma vez. Depois, segure a Tela de Início, toque em Editar > Adicionar Widget e procure "Monitor".
