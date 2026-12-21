return {
	title = "VitaBright — guida",
	subtitle = "VitaBright v2.0 · autore: devnoname120 · plugin kernel per regolare la luminosità.",
	sections = {
		{
			heading = "A cosa serve",
			text = "VitaBright estende l'intervallo di luminosità della console: permette di scendere sotto il minimo standard e salire oltre il massimo. È compatibile con i modelli OLED (PCH-1000) e LCD (PCH-2000)."
		},
		{
			heading = "Installazione tramite Vita Plugin Hub",
			text = "Il portale copia vitabright.skprx in ur0:tai, aggiunge la voce nella sezione *KERNEL e copia il file vitabright_lut.txt nella cartella tai. Dopo l'installazione è necessario riavviare la console perché il modulo kernel venga caricato.",
			table = {
				columns = {"Destinazione", "File", "Funzione"},
				rows = {
					{"KERNEL", "ur0:tai/vitabright.skprx", "Modulo plugin"},
					{"ur0:tai", "vitabright_lut.txt", "Tabella gamma OLED"}
				}
			}
		},
		{
			heading = "Uso quotidiano",
			text = "Dopo il riavvio apri Impostazioni > Suono e schermo > Luminosità (il nome può variare con la lingua di sistema) e regola il cursore. Non serve avviare un'app separata per usare il plugin."
		},
		{
			heading = "Personalizzazione OLED",
			text = "Sulla PS Vita 1000 OLED puoi personalizzare la gamma modificando vitabright_lut.txt. L'editor LUT opzionale può semplificare la creazione della tabella: durante l'installazione il portale ti chiede separatamente se installarlo. Se scegli Triangolo, viene installato soltanto il plugin.",
			table = {
				columns = {"File / strumento", "Uso"},
				rows = {
					{"vitabright_lut.txt", "Tabella effettivamente letta dal plugin"},
					{"vitabright_lut_orig.txt", "Copia informativa: non è la tabella usata dal plugin"},
					{"VitaBright LUT Editor", "Companion app opzionale per modificare la LUT"}
				}
			}
		},
		{
			heading = "Trasferimento della LUT",
			text = "Se trasferisci vitabright_lut.txt con FileZilla, imposta il tipo di trasferimento su Binary invece di Auto. Un trasferimento con conversione del testo può rendere la LUT non leggibile dal plugin."
		},
		{
			heading = "Compatibilità e attenzione",
			text = "La modifica della tabella gamma è documentata per il pannello OLED della Vita 1000. Per la Vita 2000 LCD, la personalizzazione dei livelli non è esposta dal plugin pronto all'uso e richiederebbe una ricompilazione. Non affiancare VitaBright a VitaFlux: il catalogo segnala il conflitto tra i due moduli."
		},
		{
			heading = "Fonte",
			text = "Documentazione del progetto: github.com/devnoname120/vitabright — README e sezione OLED gamma table."
		}
	}
}
