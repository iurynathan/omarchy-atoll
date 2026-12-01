# Omarchy Island

[English](README.en.md) · [Español](README.es.md)

Ilha nativa do **omarchy-shell**, feita em QML/Quickshell: relógio, clima,
mídia MPRIS, equalizador e avisos em uma pílula na barra. O painel aberto reúne
Início, Mundo, Agenda e Água. Reinicia junto com o shell; não há processo
Python, janela GTK ou autostart separado.

![Pílula na barra](docs/compact.png)
![Painel aberto](docs/expanded.png)

## Instalar ou atualizar

Requer Omarchy com `omarchy-shell` e suporte a plugins:

```bash
omarchy plugin add https://github.com/iurynathan/omarchy-island.git --enable
omarchy plugin update iurynathan.island-settings
omarchy plugin remove iurynathan.island-settings
```

Na primeira abertura do painel **Início**, a própria ilha pergunta:
- se você deseja **substituir os atalhos globais** de Calendário (`Super+Ctrl+Alt+D`) e Relógio mundial (`Super+Ctrl+Alt+E`) em `~/.config/hypr/bindings.lua` para abrirem a Agenda e o Mundo da ilha;
- e, caso os widgets padrão (`omarchy.clock`, `omarchy.weather`, `omarchy.elsewhen`) continuem ativos ao lado dela, oferece **1 clique para centralizar a ilha e ocultá-los**.

Ambas as opções continuam reversíveis a qualquer momento em **Configurações → Geral → Integração com o Omarchy** (desativar os atalhos restaura o comportamento padrão do Omarchy). Os dados da ilha ficam fora da pasta do plugin.

Dependências básicas: Quickshell e Omarchy.
Recursos usam `curl` (clima/iCal), `dbus` (`dbus-monitor`, notificações),
`libsecret` (`secret-tool`, chaveiro do iCal), `pipewire-audio` (`pw-play`, sons),
`libnotify` (`notify-send`, ações de água) e os sons `sound-theme-freedesktop`.
O áudio e MPRIS usam os serviços do Quickshell. O pacote Arch **`cava`** é
opcional para o equalizador reativo.

## Usar e personalizar

- Clique na pílula ou use hover, conforme a configuração, para abrir o painel.
  Clique direito (ou `Ctrl+,` com o painel aberto) abre as configurações. `Esc` fecha o painel.
- O painel abre a partir da posição da ilha na barra e coordena-se com os popouts nativos do Omarchy. Nas laterais, a ilha usa um formato compacto para relógio, mídia e avisos. Em Barra, use Tab e Enter para escolher uma peça e as setas do inspetor para movê-la.
- Com mais de um player disponível, escolha a fonte em Início. A escolha vale para todos os monitores na sessão e volta a Automático quando o player escolhido fecha.
- Início mostra hora, previsão, próximo compromisso (**A seguir**), bloco de foco, player, volume e calendário. Mundo mostra
  cidades/fusos com simulador de horário (**-12h a +12h**), diferença relativa e indicador dia/noite. Agenda lê iCal. Água oferece consumo com doses rápidas, lembretes e dois modelos.
- Barra permite ordenar peças, ativar/desativar, ajustar espaçamento, fonte,
  cor e tamanho com limites, além de opções próprias como formatos de data.
- Em **Informações → Início**, use as setas para ordenar os sete blocos (clima, mídia, a seguir, foco, não perturbe, calendário e relógios) e escolha quais aparecem abaixo da hora e da data. Em **Informações → Relógio**, busque uma cidade, confira a hora local e salve. É possível renomear ou remover cada um dos até 12 relógios.
- **Clima:** Início mostra a fonte e o horário dos dados, com atualização manual e previsão para as próximas seis horas. Em Informações → Clima, busque pelo nome da cidade ou use a localização automática.
- **Perfis de layout:** Em Barra, salve versões diferentes da aparência e do arranjo das peças. Importe e exporte essas preferências visuais em JSON.
- **Não perturbe:** Em Avisos, silencie a ilha por 30 minutos, por uma hora ou até desligar. O Não perturbe do Omarchy continua valendo. Ative Mostrar Não perturbe no Início para escolher a duração pelo painel e ver quando o prazo termina.
- O preview de demonstração mostra a peça selecionada mesmo desativada, com
  cenários de mídia e avisos. Também há captura da barra real. O demo não toca
  mídia, envia avisos nem altera o consumo de água.
- Mídia configura capa arredondada, players ignorados, prévia de faixa e EQ.
  Volume controla a saída PipeWire e acompanha alterações externas.
- Aparência oferece cores com seletor visual. Geral configura abertura,
  animações, hover, abas e idioma (automático, inglês, português ou espanhol).
  Sem escolha explícita do Omarchy, o idioma automático usa inglês.
- Avisos tem botões para testar imediatamente notificação, água, agenda e
  seus sons, sem cadastrar dados nem esperar; Não perturbe é respeitado.
- Avisos reúne notificações, não perturbe, água e agenda. Notificações gerais
  vêm ativadas por padrão, respeitando um `false` salvo. A prévia de música
  pode continuar com avisos gerais desligados; durante não perturbe depende
  da exceção explícita em Mídia. Sons e outros avisos continuam silenciados.

No Início, os dias com eventos mostram as cores dos calendários. Selecione um dia para abrir sua lista na Agenda. A previsão mais recente pode ser recuperada por até 24 horas após reiniciar o shell. O painel indica a data e a hora dos dados recuperados e omite as horas que já passaram.

![Configurações](docs/settings.png)

O calendário mensal fica fixo enquanto a lista de eventos rola. Os dias com compromissos são marcados e os eventos mostram o nome e a cor de cada calendário. Abra um evento para ver horários, descrição e o link da reunião, quando disponível.

- **Próxima reunião e ações rápidas na pílula:** Ative o aviso em Avisos → Agenda e ajuste a antecedência. Quando houver link de reunião, a própria pílula exibe **Entrar** em 1 clique (e os cartões da Agenda e do Início oferecem **Copiar link**). Nos lembretes de água, a pílula exibe **+250 ml** para registrar sem abrir abas. Som e Não perturbe seguem suas preferências.
- **Bloco de foco e automação de contexto:** Inicie sessões rápidas de foco (15m, 25m ou 45m) pelo Início ou IPC, com contagem na pílula e pausa opcional de notificações/água mantendo alertas de reunião. Em Avisos → Notificações, ative opcionalmente o **Modo apresentação automático** ao compartilhar/gravar tela e a **pausa de sons e água durante chamadas** com microfone ativo.
- **Modo apresentação:** Abra a ilha e clique no olho cortado ao lado das abas (ou use a detecção automática de captura). A pílula sinaliza o modo ativo. O mesmo botão desliga o modo, que vale para todos os monitores da sessão. Só o conteúdo da própria ilha é ocultado.
- **Falha ao atualizar:** Abra o status na Agenda para ver o motivo e a data da última atualização bem-sucedida. A última lista carregada fica disponível nesta sessão e seus eventos deixam de gerar avisos enquanto a fonte estiver desatualizada.

![Contagem para a próxima reunião](docs/meeting.png)
![Modo apresentação ativo](docs/presentation.png)

Adicione até 10 calendários em Avisos → Calendários. Personalize nome, cor, conta ou organização e lembretes por fonte. Na Agenda, filtre por calendário e abra um evento para ver horários e descrição. Próximos eventos cobrem 7 dias por padrão, com ajuste de 1 a 30.

Agenda aceita link iCal HTTPS/webcal, guardado no chaveiro do sistema via
`secret-tool`, sem URL no JSON ou nos argumentos dos processos. Inclui
atualização e recorrências com limites; regras não suportadas são sinalizadas
como resultado parcial. Requer chaveiro desbloqueado. Contas **Google e Spotify
via OAuth estão no backlog**, incluindo playlist e dispositivo remoto da Web
API. Players locais continuam funcionando por MPRIS, inclusive Spotify.

Configuração: `~/.config/linux-island/config.json`. Água:
`~/.local/state/linux-island/water.json`. São respeitados `XDG_CONFIG_HOME` e
`XDG_STATE_HOME`. Nomes históricos dos diretórios foram mantidos para preservar
os dados. Chaves antigas sem consumidor ficam inertes; não apague o chaveiro
para atualizar. Redefinir tudo exige confirmação na interface e não desconecta
o chaveiro iCal.

Comandos úteis:

```bash
omarchy-shell shell summon iurynathan.island-settings '{"page":"bar"}'
omarchy-shell island toggle home   # home, world, agenda, water
omarchy-shell island show agenda
omarchy-shell island hide
omarchy-shell island focus 25      # 0 ou stopFocus encerra
omarchy-shell island drink 250
omarchy restart shell
```

## Desenvolvimento e validação

O runtime está em `shell-plugin/`; para sincronizar alterações locais durante o
desenvolvimento use `./scripts/dev-sync.sh`. Toda a suíte de testes usa apenas o
runner nativo do Node.js (`node --test`, zero pacotes `npm` ou Python) e fixtures
QML puras executadas no Quickshell (`qs -p`):

```bash
node --test                         # roda toda a suíte (unitários, contratos estáticos e runtime QML)
node --test tests/unit/*.test.js    # modelos JS, manifestos, i18n, contratos QML e dev-sync (~0.4s)
node --test tests/runtime/*.test.js # testes QML isolados no Quickshell com mocks de rede/chaveiro/áudio
```

Os testes QML requerem uma sessão Omarchy/Wayland e criam diretórios temporários
isolados com mocks para lembretes/rede/chaveiro/Hyprland, sem tocar nos seus
dados reais. Antes de testes manuais que gravem preferências, faça backup do
config e restaure ao fim. Confira visualmente com `grim`; arrasto deve ser manual.
Plano, decisões, evidências e pendências estão em
[PLANO-PAINEL-CONFIGURACOES.md](docs/PLANO-PAINEL-CONFIGURACOES.md).

Licença MIT: [LICENSE](LICENSE).
