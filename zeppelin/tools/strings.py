# writes src/strings.h: the texts of the menu, six languages (only letters that are in the font)
T='''S_TITLE_OK|Last start: %d plugins, all fine|Ultimo avvio: %d plugin, tutto a posto|Dernier démarrage : %d plugins, tout va bien|Letzter Start: %d Plugins, alles in Ordnung|Último inicio: %d plugins, todo bien|Última inicialização: %d plugins, tudo certo
S_TITLE_BAD|Last start: %d plugins with an error|Ultimo avvio: %d plugin con un errore|Dernier démarrage : %d plugins en erreur|Letzter Start: %d Plugins mit Fehler|Último inicio: %d plugins con error|Última inicialização: %d plugins com erro
S_TITLE_STUCK|The last start stopped while loading|L'ultimo avvio si è fermato caricando|Le dernier démarrage s'est arrêté en chargeant|Der letzte Start blieb stehen beim Laden von|El último inicio se detuvo al cargar|A última inicialização parou ao carregar
S_TITLE_LOOP|The last two starts did not finish|Gli ultimi due avvii non sono finiti|Les deux derniers démarrages ont échoué|Die letzten zwei Starts wurden nicht fertig|Los dos últimos inicios no terminaron|As duas últimas inicializações não terminaram
S_TITLE_CUT|The last start did not finish|L'ultimo avvio non è finito|Le dernier démarrage n'a pas fini|Der letzte Start wurde nicht fertig|El último inicio no terminó|A última inicialização não terminou
S_TITLE_FIRST|No log yet: it starts from now|Nessun log: si comincia da adesso|Pas encore de journal|Noch kein Protokoll|Aún no hay registro|Ainda não há registro
S_AFTER|Last one loaded:|Ultimo caricato:|Dernier chargé :|Zuletzt geladen:|Último cargado:|Último carregado:
S_GO|Go on|Continua l'avvio|Continuer|Weiter starten|Continuar|Continuar
S_GO_D|Starts the Vita as usual, with the choices made here.|Avvia la Vita come sempre, con le scelte fatte qui.|Démarre la Vita normalement, avec les choix faits ici.|Startet die Vita wie immer, mit den hier getroffenen Einstellungen.|Inicia la Vita como siempre, con lo elegido aquí.|Inicia o Vita normalmente, com as escolhas feitas aqui.
S_SKIP|Leave out|Salta|Ignorer|Auslassen:|Omitir|Ignorar
S_SKIP_D|Starts without the plugin that stopped the last start. Only this time: config.txt does not change.|Avvia senza il plugin che ha fermato l'ultimo avvio. Solo per questa volta: config.txt non cambia.|Démarre sans le plugin qui a arrêté le dernier démarrage. Cette fois seulement : config.txt ne change pas.|Startet ohne das Plugin, das den letzten Start gestoppt hat. Nur dieses Mal: config.txt bleibt gleich.|Inicia sin el plugin que detuvo el último inicio. Solo esta vez: config.txt no cambia.|Inicia sem o plugin que parou a última inicialização. Só desta vez: config.txt não muda.
S_KILL|Turn off those with problems (%d)|Disattiva quelli con problemi (%d)|Couper ceux en erreur (%d)|Fehlerhafte abschalten (%d)|Apagar los que fallan (%d)|Desligar os com problema (%d)
S_KILL_D|Turns off in config.txt, for good, the plugin that stopped the last start and those with an error. You can turn them on again from the list or from AutoPlugin.|Spegne in config.txt, in modo definitivo, il plugin che ha fermato l'ultimo avvio e quelli con un errore. Puoi riaccenderli dalla lista o da AutoPlugin.|Coupe pour de bon dans config.txt le plugin qui a arrêté le dernier démarrage et ceux en erreur. Tu peux les réactiver depuis la liste ou AutoPlugin.|Schaltet in config.txt dauerhaft das Plugin ab, das den letzten Start gestoppt hat, und die mit Fehler. In der Liste oder in AutoPlugin lassen sie sich wieder einschalten.|Apaga para siempre en config.txt el plugin que detuvo el último inicio y los que dan error. Puedes activarlos otra vez en la lista o en AutoPlugin.|Desliga de vez no config.txt o plugin que parou a última inicialização e os com erro. Você pode religá-los na lista ou no AutoPlugin.
S_KILL_Q|Turn these off in config.txt?|Li spengo in config.txt?|Les couper dans config.txt ?|Diese in config.txt abschalten?|¿Apagarlos en config.txt?|Desligar estes no config.txt?
S_NONE|Start without plugins|Avvia senza plugin|Démarrer sans plugins|Ohne Plugins starten|Iniciar sin plugins|Iniciar sem plugins
S_NONE_D|Like holding L, but until you turn the Vita off. SD2Vita and USB storage are not mounted. henkaku.suprx still loads.|Come tenere premuto L, ma finché non spegni la Vita. SD2Vita e USB non vengono montati. henkaku.suprx si carica lo stesso.|Comme maintenir L, mais jusqu'à l'extinction. SD2Vita et USB ne sont pas montés. henkaku.suprx se charge quand même.|Wie L halten, aber bis zum Ausschalten. SD2Vita und USB werden nicht eingebunden. henkaku.suprx wird trotzdem geladen.|Como mantener L, pero hasta apagar. SD2Vita y USB no se montan. henkaku.suprx se carga igual.|Como segurar L, mas até desligar. SD2Vita e USB não são montados. henkaku.suprx ainda é carregado.
S_KEEP|Start with storage drivers only|Avvia solo con i driver memorie|Démarrer avec le stockage seul|Nur mit Speichertreibern starten|Iniciar solo con las memorias|Iniciar só com as memórias
S_KEEP_D|No plugins except those for SD2Vita and USB storage (StorageMgr, YAMT, gamesd, usbmc...).|Nessun plugin, tranne quelli per SD2Vita e USB (StorageMgr, YAMT, gamesd, usbmc...).|Aucun plugin sauf ceux de SD2Vita et USB (StorageMgr, YAMT, gamesd, usbmc...).|Keine Plugins außer denen für SD2Vita und USB (StorageMgr, YAMT, gamesd, usbmc...).|Ningún plugin salvo los de SD2Vita y USB (StorageMgr, YAMT, gamesd, usbmc...).|Nenhum plugin, exceto os de SD2Vita e USB (StorageMgr, YAMT, gamesd, usbmc...).
S_LIST|Plugins one by one|Plugin uno per uno|Plugins un par un|Plugins einzeln|Plugins uno por uno|Plugins um por um
S_LIST_D|Leave out single plugins this time, or turn them off in config.txt.|Salta singoli plugin solo stavolta, o spegnili in config.txt.|Ignorer des plugins cette fois, ou les couper dans config.txt.|Einzelne Plugins diesmal auslassen oder in config.txt abschalten.|Omite plugins solo esta vez, o apágalos en config.txt.|Ignore plugins só desta vez, ou desligue-os no config.txt.
S_UX0|Mount on ux0:|Memoria su ux0:|Monter sur ux0:|Auf ux0: einbinden|Montar en ux0:|Montar em ux0:
S_UX0_D|Which memory becomes ux0: for this start only. SD2Vita and USB need their driver among the plugins. Left / right changes it.|Quale memoria diventa ux0:, solo per questo avvio. SD2Vita e USB hanno bisogno del loro driver tra i plugin. Sinistra / destra per cambiare.|Quelle mémoire devient ux0:, pour ce démarrage seulement. SD2Vita et USB ont besoin de leur pilote. Gauche / droite pour changer.|Welcher Speicher ux0: wird, nur für diesen Start. SD2Vita und USB brauchen ihren Treiber. Links / rechts ändert es.|Qué memoria será ux0:, solo en este inicio. SD2Vita y USB necesitan su controlador. Izquierda / derecha para cambiar.|Qual memória será ux0:, só nesta inicialização. SD2Vita e USB precisam do driver. Esquerda / direita para mudar.
S_LOG|Logs of the last starts|Log degli ultimi avvii|Journaux des démarrages|Protokolle der letzten Starts|Registros de los inicios|Registros das inicializações
S_LOG_D|What loaded, in which order, and with what result. The files are in ur0:tai/zeppelin.|Cosa si è caricato, in che ordine e con che risultato. I file sono in ur0:tai/zeppelin.|Ce qui a été chargé, dans quel ordre et avec quel résultat. Fichiers dans ur0:tai/zeppelin.|Was geladen wurde, in welcher Reihenfolge und mit welchem Ergebnis. Dateien in ur0:tai/zeppelin.|Qué se cargó, en qué orden y con qué resultado. Archivos en ur0:tai/zeppelin.|O que carregou, em que ordem e com que resultado. Arquivos em ur0:tai/zeppelin.
S_SONY|Sony recovery (Safe Mode)|Recovery Sony (Safe Mode)|Récupération Sony (Safe Mode)|Sony Safe Mode|Recuperación Sony (Safe Mode)|Recuperação Sony (Safe Mode)
S_SONY_D|Turns the Vita off. Then hold R + PS + power for 5 seconds. A plugin has no known safe way to open it by itself.|Spegne la Vita. Poi tieni premuti R + PS + accensione per 5 secondi. Non c'è un modo sicuro conosciuto per aprirla da un plugin.|Éteint la Vita. Puis maintiens R + PS + marche 5 secondes. Aucun moyen sûr connu de l'ouvrir depuis un plugin.|Schaltet die Vita aus. Dann R + PS + Einschalttaste 5 Sekunden halten. Es ist kein sicherer Weg bekannt, ihn per Plugin zu öffnen.|Apaga la Vita. Luego mantén R + PS + encendido 5 segundos. No se conoce una forma segura de abrirla desde un plugin.|Desliga o Vita. Depois segure R + PS + ligar por 5 segundos. Não há forma segura conhecida de abri-la por um plugin.
S_RESTART|Restart|Riavvia|Redémarrer|Neu starten|Reiniciar|Reiniciar
S_RESTART_D|Restarts the Vita. The choices made here are lost.|Riavvia la Vita. Le scelte fatte qui si perdono.|Redémarre la Vita. Les choix faits ici sont perdus.|Startet die Vita neu. Die Einstellungen hier gehen verloren.|Reinicia la Vita. Lo elegido aquí se pierde.|Reinicia o Vita. As escolhas feitas aqui se perdem.
S_OFF|Turn off|Spegni|Éteindre|Ausschalten|Apagar|Desligar
S_OFF_D|Turns the Vita off.|Spegne la Vita.|Éteint la Vita.|Schaltet die Vita aus.|Apaga la Vita.|Desliga o Vita.
S_FOUND|Errors found|Errori rilevati|Erreurs trouvées|Gefundene Fehler|Errores encontrados|Erros encontrados
S_NOERR|No errors in the last start|Nessun errore nell'ultimo avvio|Aucune erreur au dernier démarrage|Keine Fehler beim letzten Start|Sin errores en el último inicio|Nenhum erro na última inicialização
S_NOLIST|config.txt cannot be read|Non riesco a leggere config.txt|config.txt illisible|config.txt ist nicht lesbar|No se puede leer config.txt|Não foi possível ler config.txt
S_NOTFIRST|Tai Zeppelin is not the first plugin under *KERNEL: those above it are not checked.|Tai Zeppelin non è il primo plugin sotto *KERNEL: quelli sopra non vengono controllati.|Tai Zeppelin n'est pas le premier sous *KERNEL : ceux au-dessus ne sont pas contrôlés.|Tai Zeppelin steht nicht an erster Stelle unter *KERNEL: die darüber werden nicht geprüft.|Tai Zeppelin no es el primero en *KERNEL: los de encima no se comprueban.|O Tai Zeppelin não é o primeiro em *KERNEL: os de cima não são verificados.
S_ON|on|acceso|actif|an|activo|ligado
S_THIS|not this time|non stavolta|pas cette fois|diesmal nicht|esta vez no|desta vez não
S_LINEOFF|off|spento|coupé|aus|apagado|desligado
S_R_OK|fine|a posto|bon|gut|bien|certo
S_R_SKIPPED|left out|saltato|ignoré|ausgelassen|omitido|ignorado
S_R_STUCK|never finished loading|non ha finito di caricarsi|n'a pas fini de charger|wurde nicht fertig geladen|no terminó de cargar|não terminou de carregar
S_R_REFUSED|did not want to start|non è voluto partire|a refusé de démarrer|wollte nicht starten|no quiso iniciar|não quis iniciar
S_R_MISSING|the file is missing|il file manca|le fichier manque|die Datei fehlt|falta el archivo|falta o arquivo
S_R_NEEDS|needs another plugin or firmware|vuole un altro plugin o firmware|demande un autre plugin ou firmware|braucht anderes Plugin/Firmware|necesita otro plugin o firmware|precisa de outro plugin ou firmware
S_R_MEMORY|not enough memory|memoria insufficiente|mémoire insuffisante|zu wenig Speicher|memoria insuficiente|memória insuficiente
S_R_TWICE|was already loaded|era già caricato|déjà chargé|war schon geladen|ya estaba cargado|já estava carregado
S_R_ERROR|error|errore|erreur|Fehler|error|erro
S_K_OK|Select|Scegli|Choisir|Wählen|Elegir|Escolher
S_K_BACK|Back|Indietro|Retour|Zurück|Volver|Voltar
S_K_SKIP|Not this time|Non stavolta|Pas cette fois|Diesmal nicht|Esta vez no|Desta vez não
S_K_FILE|On / off in config.txt|Acceso / spento in config.txt|Actif / coupé dans config.txt|An / aus in config.txt|Activar / apagar en config.txt|Ligar / desligar no config.txt
S_K_OTHER|Older / newer|Più vecchio / più nuovo|Plus ancien / récent|Älter / neuer|Anterior / siguiente|Mais antigo / novo
S_SAVE|Write the changes in config.txt? A copy of the old one goes to ur0:tai/zeppelin/config.bak.|Scrivo le modifiche in config.txt? Una copia di quello vecchio va in ur0:tai/zeppelin/config.bak.|Écrire les changements dans config.txt ? L'ancien est copié dans ur0:tai/zeppelin/config.bak.|Änderungen in config.txt schreiben? Eine Kopie der alten kommt nach ur0:tai/zeppelin/config.bak.|¿Escribir los cambios en config.txt? El anterior se copia en ur0:tai/zeppelin/config.bak.|Gravar as mudanças no config.txt? O antigo é copiado para ur0:tai/zeppelin/config.bak.
S_SAVED|config.txt updated|config.txt aggiornato|config.txt mis à jour|config.txt aktualisiert|config.txt actualizado|config.txt atualizado
S_FAILED|Not written: config.txt is as before|Non scritto: config.txt è come prima|Non écrit : config.txt est inchangé|Nicht geschrieben: config.txt ist wie vorher|No escrito: config.txt sigue igual|Não gravado: config.txt está como antes
S_YES|Yes|Sì|Oui|Ja|Sí|Sim
S_NO|No|No|Non|Nein|No|Não
S_SURE|Turn the Vita off now?|Spengo la Vita adesso?|Éteindre la Vita maintenant ?|Vita jetzt ausschalten?|¿Apagar la Vita ahora?|Desligar o Vita agora?
S_AUTO|Goes on by itself in %d s. Press any button to stop.|Prosegue da solo tra %d s. Premi un tasto per fermarlo.|Continue seul dans %d s. Appuie sur une touche pour arrêter.|Geht in %d s von selbst weiter. Taste drücken zum Anhalten.|Sigue solo en %d s. Pulsa un botón para parar.|Continua sozinho em %d s. Aperte um botão para parar.
S_U0|automatic|automatico|automatique|automatisch|automático|automático
S_U1|Sony memory card|scheda Sony|carte Sony|Sony-Karte|tarjeta Sony|cartão Sony
S_U2|internal memory|memoria interna|mémoire interne|interner Speicher|memoria interna|memória interna
S_U3|SD2Vita|SD2Vita|SD2Vita|SD2Vita|SD2Vita|SD2Vita
S_U4|USB|USB|USB|USB|USB|USB'''
rows=[r.split('|') for r in T.split('\n')]
for r in rows: assert len(r)==7,(r[0],len(r)); assert len({x.count('%d') for x in r[1:]})==1,r[0]
q=lambda s:'"'+s.replace('"','\\"')+'"'
o='// Written by tools/strings.py\n#pragma once\nenum { '+', '.join(r[0] for r in rows)+', S_COUNT };\n#define LANGS 6\n'
o+='static const char *const LANG_ID[LANGS] __attribute__((unused)) = { "en", "it", "fr", "de", "es", "pt" };\n#ifdef ZEP_TEXTS\nstatic const char *const TEXTS[LANGS][S_COUNT] = {\n'
for l in range(1,7): o+='\t{ '+',\n\t  '.join(q(r[l]) for r in rows)+' },\n'
open('src/strings.h','w',encoding='utf-8').write(o+'};\n#endif\n')
USED=set(''.join(''.join(r[1:]) for r in rows))
