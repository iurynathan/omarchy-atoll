# Atoll

[![CI](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml/badge.svg)](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml) [![CodeQL](https://github.com/iurynathan/omarchy-atoll/actions/workflows/codeql.yml/badge.svg)](https://github.com/iurynathan/omarchy-atoll/actions/workflows/codeql.yml)

[English](README.en.md) · [Español](README.es.md)

O Atoll é uma ilha dinâmica para a barra do [Omarchy](https://omarchy.org). A pílula mostra
hora, clima, música e avisos; ao abrir, vira um painel com Início, Mundo, Agenda
e Água. É um plugin nativo do `omarchy-shell` em QML: reinicia junto com o shell,
segue o tema ativo e não roda nenhum processo à parte.

![Pílula na barra](docs/compact.png)

<p>
  <img src="docs/expanded.png" alt="Início" width="32%">
  <img src="docs/agenda.png" alt="Agenda" width="32%">
  <img src="docs/world.png" alt="Mundo" width="32%">
</p>

## Instalar

Requer Omarchy com `omarchy-shell` e suporte a plugins.

```bash
omarchy plugin add https://github.com/iurynathan/omarchy-atoll.git --enable
```

Para atualizar ou remover:

```bash
omarchy plugin update iurynathan.atoll
omarchy plugin remove iurynathan.atoll
```

Quem instalou a versão anterior, chamada Omarchy Island (`iurynathan.island-settings`),
troca pela nova com os comandos abaixo. As preferências, a água e os calendários
são mantidos, e os atalhos do Omarchy são atualizados sozinhos.

```bash
omarchy plugin remove iurynathan.island-settings
omarchy plugin add https://github.com/iurynathan/omarchy-atoll.git --enable
```

Na primeira abertura, o Início oferece duas integrações, ambas reversíveis em
**Configurações → Geral → Integração com o Omarchy**:

- trocar os atalhos de Calendário (`Super+Ctrl+Alt+D`) e Relógio mundial
  (`Super+Ctrl+Alt+E`) para abrirem a Agenda e o Mundo da ilha;
- centralizar a ilha e ocultar os widgets padrão de relógio, clima e fuso.

Usa `curl` (clima e iCal), `libsecret` (chaveiro), `pipewire-audio` (sons) e
`libnotify` (notificações da água). Opcionais: `cava` para o equalizador reativo
e `sound-theme-freedesktop` para os sons de aviso.

## O que a ilha faz

**Pílula.** Mostra as peças que você escolher: hora, data, clima, capa, faixa,
controles, equalizador, volume. Avisos aparecem nela em três níveis: calma
(música, foco), atenção (reunião em até 5 minutos, lembrete de água) e agora
(reunião em andamento). Quando a reunião tem link, o botão **Entrar** fica na
própria pílula; no lembrete de água, um botão registra um copo sem abrir nada.

![Contagem para a próxima reunião](docs/meeting.png)

**Início.** O que importa agora vem primeiro: uma reunião em até 30 minutos ou
um bloco de foco ativo sobem para o topo com destaque. Abaixo ficam clima,
música, Não perturbe e a semana atual com os dias que têm eventos.

**Mundo.** Até 12 cidades, com a diferença de horário e um controle para simular
outro horário (de −12 h a +12 h).

**Agenda.** Até 10 calendários iCal (Google, Outlook, iCloud). O link fica no
chaveiro do sistema, nunca no arquivo de configuração. Mostra o mês, os próximos
eventos, filtro por calendário, detalhes do evento e o link da reunião.

**Água.** Meta diária, doses rápidas, desfazer a última dose e lembretes dentro
de um horário.

<p>
  <img src="docs/water.png" alt="Água" width="49%">
  <img src="docs/presentation.png" alt="Modo apresentação" width="49%">
</p>

**Modo apresentação.** O botão de olho cortado no painel esconde eventos,
notificações e música da ilha em todos os monitores. Pode ligar sozinho ao
compartilhar ou gravar a tela (Avisos → Notificações).

## Configurações

Clique com o botão direito na pílula, use a engrenagem do painel ou `Ctrl+,`.

![Configurações](docs/settings.png)

| Aba | O que tem |
|---|---|
| Barra | ordem das peças, opções de cada peça, perfis de layout, prévia ao vivo |
| Mídia | estilo do equalizador, capa, players ignorados, prévia de faixa |
| Aparência | cores, fonte e tamanho |
| Informações | relógio, cidades, clima, calendário e a ordem dos blocos do Início |
| Avisos | calendários, notificações, Não perturbe, água e agenda, com botões de teste |
| Geral | abertura, hover, abas, integração com o Omarchy, idioma e restaurar padrões |

Ações que apagam algo (restaurar layout, peça, cidade, água de hoje, tudo) pedem
um segundo clique.

## Mouse e teclado

| Onde | Ação |
|---|---|
| Pílula | clique abre o painel · botão do meio toca/pausa · roda ajusta o volume · direito abre as Configurações |
| Painel | `1`–`4` ou `←`/`→` trocam de aba · `Ctrl+,` abre as Configurações · `Esc` fecha |
| Configurações | `1`–`6` trocam de aba · `PgUp`/`PgDn` rolam · `Esc` fecha |

Aberto por hover, o painel não toma o teclado de quem está digitando; um clique
dentro dele passa o teclado para o painel.

Pela linha de comando:

```bash
omarchy-shell atoll show agenda     # home, world, agenda, water
omarchy-shell atoll toggle home
omarchy-shell atoll hide
omarchy-shell atoll settings alerts # bar, media, look, information, alerts, general
omarchy-shell atoll focus 25        # 0 encerra
omarchy-shell atoll drink 250
```

## Segurança

Cada push e PR passa pelo [CI](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml):

- o validador oficial do Omarchy (`omarchy plugin validate`), o mesmo que roda no `omarchy plugin add`;
- testes de unidade e de contrato, incluindo um contrato de segurança;
- busca de segredos em todo o histórico (Gitleaks), análise do código e dos workflows (CodeQL e zizmor) e ShellCheck.

O contrato de segurança ([tests/unit/security_contracts.test.js](tests/unit/security_contracts.test.js)) falha o CI se o plugin:

- executar um programa fora da lista conhecida, ou executar qualquer coisa por meio de um shell;
- acessar um endereço que não seja `api.open-meteo.com`, `geocoding-api.open-meteo.com` ou `ipwho.is`, ou usar HTTP sem TLS;
- abrir um link sem passar pelo filtro que só aceita `https://`;
- incluir symlinks, binários ou arquivos executáveis.

O plugin não tem dependências de terceiros. Os links iCal ficam no chaveiro do
sistema e são passados ao `curl` pela entrada padrão, nunca como argumento.

## Dados

| Arquivo | Conteúdo |
|---|---|
| `~/.config/linux-island/config.json` | preferências |
| `~/.local/state/linux-island/water.json` | consumo de água do dia |
| `~/.cache/linux-island/` | última previsão e localização |
| chaveiro do sistema | links iCal |

`XDG_CONFIG_HOME`, `XDG_STATE_HOME` e `XDG_CACHE_HOME` são respeitados. O nome
`linux-island` vem do projeto original e foi mantido para preservar os dados.

## Desenvolvimento

O código fica em `shell-plugin/`. Para testar uma alteração no seu desktop:

```bash
./scripts/dev-sync.sh
```

Os testes usam só o runner do Node.js e o Quickshell, sem dependências `npm`:

```bash
node --test tests/unit/*.test.js                 # modelos, contratos e i18n
node --test --test-concurrency=1 tests/runtime/  # componentes QML no Quickshell
```

Os testes de runtime precisam de uma sessão Wayland do Omarchy e rodam em
diretórios temporários, sem tocar nos seus dados.

## Créditos e licença

Começou como o [linux-island](https://github.com/mrlazarias/linux-island), de
Murilo Azarias. Licença MIT: [LICENSE](LICENSE).
