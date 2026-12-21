return {
	title = "rePatch — guida",
	subtitle = "rePatch v3.0 · autore del catalogo: dots-tb · modulo kernel per patch dei contenuti di gioco.",
	sections = {
		{
			heading = "A cosa serve",
			text = "rePatch consente di sostituire o integrare file di un gioco usando una cartella dedicata sulla memoria ux0. È usato per patch di traduzione, modifiche e contenuti sostitutivi. Il plugin non contiene di per sé le patch dei singoli giochi: i file vanno forniti separatamente e devono corrispondere al titolo corretto."
		},
		{
			heading = "Installazione del modulo",
			text = "Installa repatch.skprx dal portale. Il modulo viene copiato in ur0:tai e registrato sotto *KERNEL. Riavvia la console per caricarlo.",
			table = {
				columns = {"Destinazione", "Contenuto"},
				rows = {
					{"KERNEL", "ur0:tai/repatch.skprx"},
					{"ux0:", "cartella RePatch con patch per i giochi"}
				}
			}
		},
		{
			heading = "Struttura dei contenuti",
			text = "Crea la cartella ux0:rePatch e al suo interno una sottocartella con il Title ID esatto del gioco. Inserisci lì i file della patch rispettando la struttura di cartelle prevista dal pacchetto della patch.",
			table = {
				columns = {"Percorso di esempio", "Significato"},
				rows = {
					{"ux0:rePatch/", "Cartella principale"},
					{"ux0:rePatch/PCSG00351/", "Patch del gioco con Title ID PCSG00351"},
					{"ux0:rePatch/PCSG00351/data/", "File sostitutivi, se previsti dal pacchetto"}
				}
			}
		},
		{
			heading = "Procedura consigliata",
			text = "Prima di copiare i file, controlla il Title ID del gioco e leggi le istruzioni della patch specifica. Estrai la patch mantenendo la struttura interna delle cartelle; non rinominare file o directory senza indicazione dell'autore. Avvia il gioco solo dopo aver verificato il percorso."
		},
		{
			heading = "Risoluzione dei problemi",
			text = "Se la patch non viene applicata, controlla che il plugin sia attivo sotto *KERNEL, che la console sia stata riavviata e che il Title ID sia esatto. Se la console non completa l'avvio dopo una modifica alla configurazione, usa il tasto L durante l'avvio per saltare temporaneamente i plugin e correggi config.txt."
		},
		{
			heading = "Disinstallazione",
			text = "Il comando Disinstalla del portale rimuove la voce taiHEN del plugin ma, per sicurezza, lascia i file sulla memoria. La cartella ux0:rePatch contiene patch di gioco e non viene eliminata automaticamente: rimuovi soltanto le cartelle dei titoli che non vuoi più mantenere, dopo averne fatto una copia se necessario."
		},
		{
			heading = "Fonte",
			text = "Riferimenti: documentazione di rePatch e guide di installazione delle patch Vita; verifica sempre le istruzioni specifiche del pacchetto che stai installando."
		}
	}
}
