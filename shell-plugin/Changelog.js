.pragma library

// Novidades de cada versão, da mais nova para a mais antiga. É a fonte do que
// Configurações → Geral → Novidades mostra; o CHANGELOG.md da raiz repete o texto
// em inglês, e um teste confere que as versões batem com ele e com o manifest.
var releases = [
  {
    version: "1.3.1",
    date: "2026-12-15",
    items: {
      en: [
        "A calendar no longer shows “No iCal calendar connected” for good when the system keyring is still locked as the shell starts. A keyring error now says so, and a saved calendar that is not found is looked up again after 1, 2, 4 and 8 minutes, then every 15 minutes, so it connects once the keyring unlocks.",
        "Settings open without an error on Omarchy 4.6.1, and the keyboard works in them again (Esc, arrows)."
      ],
      pt: [
        "Uma agenda não fica mais em “Nenhum calendário iCal conectado” para sempre quando o chaveiro do sistema ainda está travado ao iniciar o shell. Um erro do chaveiro agora aparece como tal, e uma agenda salva que não é encontrada é procurada de novo depois de 1, 2, 4 e 8 minutos e, depois, a cada 15 minutos, conectando assim que o chaveiro é destravado.",
        "As Configurações abrem sem erro no Omarchy 4.6.1, e o teclado volta a funcionar nelas (Esc, setas)."
      ],
      es: [
        "Un calendario ya no se queda en “Ningún calendario iCal conectado” para siempre cuando el llavero del sistema sigue bloqueado al iniciar el shell. Un error del llavero ahora se muestra como tal, y un calendario guardado que no se encuentra se vuelve a buscar tras 1, 2, 4 y 8 minutos y, después, cada 15 minutos, y se conecta en cuanto se desbloquea el llavero.",
        "Los Ajustes se abren sin error en Omarchy 4.6.1, y el teclado vuelve a funcionar en ellos (Esc, flechas)."
      ]
    }
  },
  {
    version: "1.3.0",
    date: "2026-12-08",
    items: {
      en: [
        "Google links open in a calendar's account only after you turn on “Open Google links in this account” for that calendar in Settings → Alerts. Until then, an email saved as the account is only a label and is not sent to Google; copying links with the account needs it on too."
      ],
      pt: [
        "Links do Google só abrem na conta da agenda depois que você liga “Abrir links do Google nesta conta” nessa agenda, em Configurações → Avisos. Até lá, um e-mail salvo como conta é só um rótulo e não vai para o Google; copiar o link com a conta também depende disso."
      ],
      es: [
        "Los enlaces de Google solo se abren en la cuenta del calendario después de activar “Abrir los enlaces de Google en esta cuenta” en ese calendario, en Ajustes → Avisos. Hasta entonces, un correo guardado como cuenta es solo una etiqueta y no se envía a Google; copiar el enlace con la cuenta también lo necesita."
      ]
    }
  },
  {
    version: "1.2.0",
    date: "2026-12-08",
    items: {
      en: [
        "What's new: this list now shows in Settings → General.",
        "A calendar that keeps failing to download (a revoked link, for example) is retried after 1, 2, 4 and 8 minutes, then only every 15 minutes, instead of every minute.",
        "While a calendar is about to download, its refresh button stays disabled, and a refresh in that moment no longer downloads it twice."
      ],
      pt: [
        "Novidades: esta lista agora aparece em Configurações → Geral.",
        "Uma agenda que continua falhando ao baixar (um link revogado, por exemplo) é tentada de novo depois de 1, 2, 4 e 8 minutos e, depois, só a cada 15 minutos, em vez de a cada minuto.",
        "Enquanto uma agenda está para baixar, o botão de atualizar fica desabilitado, e atualizar nesse momento não baixa mais duas vezes."
      ],
      es: [
        "Novedades: esta lista ahora aparece en Ajustes → General.",
        "Un calendario que sigue fallando al descargarse (un enlace revocado, por ejemplo) se reintenta tras 1, 2, 4 y 8 minutos y, después, solo cada 15 minutos, en lugar de cada minuto.",
        "Mientras un calendario está por descargarse, su botón de actualizar queda desactivado, y actualizar en ese momento ya no lo descarga dos veces."
      ]
    }
  },
  {
    version: "1.1.1",
    date: "2026-12-08",
    items: {
      en: [
        "A meeting within 5 minutes or in progress stays in the pill ahead of app notifications, so Join no longer disappears.",
        "When a calendar download fails, it retries on its own after about a minute instead of silencing meeting reminders for up to 15 minutes.",
        "Muting the microphone during a call no longer turns call detection off, so “Pause sounds and water during calls” keeps working.",
        "World → Simulate time uses each city's offset at the simulated moment, so times across a daylight saving change are right."
      ],
      pt: [
        "Uma reunião a até 5 minutos ou em andamento fica na pílula na frente das notificações de apps, e o Entrar não some mais.",
        "Quando o download de uma agenda falha, ela tenta de novo sozinha em cerca de um minuto, em vez de calar os avisos de reunião por até 15 minutos.",
        "Mutar o microfone durante uma chamada não desliga mais a detecção de chamada, e “Pausar sons e água durante chamadas” continua valendo.",
        "Mundo → Simular horário usa o fuso de cada cidade no horário simulado, e as horas ficam certas perto da troca de horário de verão."
      ],
      es: [
        "Una reunión que empieza en los próximos 5 minutos o que ya está en curso queda en la píldora por delante de las notificaciones de apps, y Unirse ya no desaparece.",
        "Cuando falla la descarga de un calendario, se reintenta sola en un minuto aproximadamente, en lugar de silenciar los avisos de reunión hasta 15 minutos.",
        "Silenciar el micrófono durante una llamada ya no apaga la detección de llamada, y “Pausar sonidos y agua durante llamadas” sigue funcionando.",
        "Mundo → Simular hora usa la zona horaria de cada ciudad en el momento simulado, y las horas son correctas cerca del cambio de horario de verano."
      ]
    }
  },
  {
    version: "1.1.0",
    date: "2026-12-01",
    items: {
      en: [
        "Google links (Meet, Calendar, Docs, Drive) open in the calendar's account when the calendar has an email, with an option to include the account in copied links."
      ],
      pt: [
        "Links do Google (Meet, Agenda, Docs, Drive) abrem na conta da agenda quando ela tem um e-mail, com opção de incluir a conta nos links copiados."
      ],
      es: [
        "Los enlaces de Google (Meet, Calendar, Docs, Drive) se abren en la cuenta del calendario cuando tiene un correo, con opción de incluir la cuenta en los enlaces copiados."
      ]
    }
  },
  {
    version: "1.0.0",
    date: "2026-11-30",
    items: {
      en: [
        "First release on the Omarchy plugin marketplace: the pill with time, weather, music and alerts, and the panel with Home, World, Agenda and Water."
      ],
      pt: [
        "Primeira versão no marketplace de plugins do Omarchy: a pílula com hora, clima, música e avisos, e o painel com Início, Mundo, Agenda e Água."
      ],
      es: [
        "Primera versión en el marketplace de plugins de Omarchy: la píldora con hora, clima, música y avisos, y el panel con Inicio, Mundo, Agenda y Agua."
      ]
    }
  }
]

// Itens no idioma pedido, com o inglês quando faltar a tradução.
function entries(language, count) {
  return releases.slice(0, count).map(function(release) {
    return { version: release.version, date: release.date, items: release.items[language] || release.items.en }
  })
}
