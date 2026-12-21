return {
	title = "0syscall6 — guida",
	subtitle = "Versione catalogata: v1.3 · autore: SKGleba · modulo kernel.",
	sections = {
		{
			heading = "Cosa modifica",
			text = "0syscall6 applica una patch a syscall 6 del secure kernel: rimuove i controlli di versione firmware e SDK sui SELF e alcuni controlli della lista RVK. Può permettere l'avvio di alcuni giochi o applicazioni costruiti per firmware più recenti, a condizione che non richiedano chiavi non disponibili sul firmware installato."
		},
		{
			heading = "Destinazione",
			text = "La versione standard inserita nel catalogo è il modulo 0syscall6.skprx. AutoPlugin2 lo installa nella sezione kernel e registra il percorso sotto ur0:tai.",
			table = {
				columns = {"Sezione", "File", "Azione"},
				rows = {
					{"KERNEL", "ur0:tai/0syscall6.skprx", "Caricamento all'avvio"},
					{"config.txt", "*KERNEL", "Voce taiHEN"}
				}
			}
		},
		{
			heading = "Procedura",
			text = "Installa il plugin dal portale, verifica che sia presente una sola soluzione per questo tipo di patch e riavvia la console. Non è un'app da avviare dalla LiveArea: è un modulo kernel caricato da taiHEN."
		},
		{
			heading = "Non affiancarlo a reF00D",
			text = "0syscall6 è il sostituto moderno della funzione che in precedenza veniva coperta da reF00D. AutoPlugin2 rimuove la voce reF00D quando installa 0syscall6. Evita di aggiungere manualmente entrambe le soluzioni nella configurazione."
		},
		{
			heading = "Varianti speciali",
			text = "Il progetto upstream distingue build standard, HFW e psp2renga. La voce standard del catalogo non va considerata intercambiabile con le varianti speciali: chi usa HFW o psp2renga deve seguire le note specifiche del progetto e scegliere il binario adatto. La variante renga può richiedere il framework psp2renga e un file kprx_auth_sm.bin; la variante HFW evita un problema di ripresa dallo standby riportato dal progetto."
		},
		{
			heading = "Limiti",
			text = "0syscall6 non aggiorna il firmware, non aggiunge chiavi mancanti e non garantisce l'esecuzione di ogni titolo più recente. Agisce solo sui controlli descritti dal progetto: requisiti di firmware e disponibilità delle chiavi restano determinanti."
		},
		{
			heading = "Fonte",
			text = "Documentazione dell'autore: github.com/SKGleba/0syscall6 — README e note sulle varianti."
		}
	}
}
