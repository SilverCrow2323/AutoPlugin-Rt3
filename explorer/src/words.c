// Explorer: the words
#include "words.h"
static const char *const TABLE[W_COUNT][LANGUAGES] = {
	[W_ALL] = {"All the Memories", "Tutte le memorie", "Toutes les mémoires", "Todas las memorias", "Alle Speicher", "Todas as memórias"},
	[W_ALL_HINT] = {"Memory card, internal memory, USB, SD2Vita, cartridge: open, copy, move, rename, delete.", "Memory card, memoria interna, USB, SD2Vita, cartuccia: apri, copia, sposta, rinomina, elimina.", "Carte mémoire, mémoire interne, USB, SD2Vita, cartouche : ouvrir, copier, déplacer, renommer, supprimer.", "Tarjeta de memoria, memoria interna, USB, SD2Vita, cartucho: abrir, copiar, mover, renombrar, eliminar.", "Speicherkarte, interner Speicher, USB, SD2Vita, Spielkarte: öffnen, kopieren, verschieben, umbenennen, löschen.", "Cartão de memória, memória interna, USB, SD2Vita, cartucho: abrir, copiar, mover, renomear, apagar."},
	[W_DATA_HINT] = {"The folder of homebrew.", "La cartella degli homebrew.", "Le dossier des homebrews.", "La carpeta de los homebrew.", "Der Ordner der Homebrews.", "A pasta dos homebrews."},
	[W_TAI_HINT] = {"The folder of the plugins, with config.txt.", "La cartella dei plugin, con config.txt.", "Le dossier des plugins, avec config.txt.", "La carpeta de los plugins, con config.txt.", "Der Ordner der Plugins, mit config.txt.", "A pasta dos plugins, com config.txt."},
	[W_SYSTEM] = {"Show System Partitions", "Mostra le partizioni di sistema", "Afficher les partitions système", "Mostrar las particiones del sistema", "Systempartitionen anzeigen", "Mostrar as partições do sistema"},
	[W_SYSTEM_HINT] = {"They can only be looked at: from there you copy, you never change anything.", "Si possono solo guardare: da lì si copia, non si cambia mai niente.", "En lecture seule : on peut en copier, jamais y modifier.", "Solo se pueden mirar: desde ahí se copia, nunca se cambia nada.", "Nur zum Ansehen: Kopieren geht, ändern nie.", "Só para ver: dá para copiar de lá, nunca alterar."},
	[W_ABOUT] = {"File Explorer %s, by sirpips [SPDW Factory Lab]. Its look comes from File Manager by WolffsRoom.", "Esplora Risorse %s, di sirpips [SPDW Factory Lab]. L'aspetto viene da File Manager di WolffsRoom.", "Explorateur de fichiers %s, par sirpips [SPDW Factory Lab]. L'apparence vient de File Manager de WolffsRoom.", "Explorador de archivos %s, de sirpips [SPDW Factory Lab]. El aspecto viene de File Manager de WolffsRoom.", "Datei-Explorer %s, von sirpips [SPDW Factory Lab]. Das Aussehen stammt vom File Manager von WolffsRoom.", "Explorador de arquivos %s, de sirpips [SPDW Factory Lab]. O visual vem do File Manager de WolffsRoom."},
	[W_E_LOAD] = {"The explorer did not open.", "Esplora Risorse non si è aperto.", "L'explorateur ne s'est pas ouvert.", "El explorador no se abrió.", "Der Explorer konnte nicht geöffnet werden.", "O explorador não abriu."},
	[W_E_FILES] = {"A part of the explorer is missing or did not start. Install it again from AutoPlugin and restart the Vita.", "Una parte di Esplora Risorse manca o non è partita. Reinstallalo da AutoPlugin e riavvia la Vita.", "Une partie de l'explorateur manque ou n'a pas démarré. Réinstallez-le avec AutoPlugin et redémarrez la Vita.", "Falta una parte del explorador o no arrancó. Instálalo de nuevo desde AutoPlugin y reinicia la Vita.", "Ein Teil des Explorers fehlt oder ist nicht gestartet. Installiere ihn mit AutoPlugin neu und starte die Vita neu.", "Falta uma parte do explorador ou não iniciou. Instale de novo pelo AutoPlugin e reinicie a Vita."},
	[W_UX0] = {"Memory Card", "Memory card", "Carte mémoire", "Tarjeta de memoria", "Speicherkarte", "Cartão de memória"},
	[W_UR0] = {"Internal Memory", "Memoria interna", "Mémoire interne", "Memoria interna", "Interner Speicher", "Memória interna"},
	[W_UMA0] = {"USB or Second Memory", "USB o seconda memoria", "USB ou seconde mémoire", "USB o segunda memoria", "USB oder zweiter Speicher", "USB ou segunda memória"},
	[W_IMC0] = {"Internal Memory Card", "Memory card interna", "Carte mémoire interne", "Tarjeta de memoria interna", "Interne Speicherkarte", "Cartão de memória interno"},
	[W_XMC0] = {"Sony Memory Card", "Memory card Sony", "Carte mémoire Sony", "Tarjeta de memoria Sony", "Sony-Speicherkarte", "Cartão de memória Sony"},
	[W_GRW0] = {"SD2Vita", "SD2Vita", "SD2Vita", "SD2Vita", "SD2Vita", "SD2Vita"},
	[W_GRO0] = {"Game Cartridge", "Cartuccia di gioco", "Cartouche de jeu", "Cartucho de juego", "Spielkarte", "Cartucho de jogo"},
	[W_DATA] = {"Homebrew Data", "Dati degli homebrew", "Données des homebrews", "Datos de los homebrew", "Homebrew-Daten", "Dados dos homebrews"},
	[W_TAI] = {"Plugins", "Plugin", "Plugins", "Plugins", "Plugins", "Plugins"},
	[W_PICTURES] = {"Pictures", "Immagini", "Images", "Imágenes", "Bilder", "Imagens"},
	[W_MUSIC] = {"Music", "Musica", "Musique", "Música", "Musik", "Música"},
	[W_PSP] = {"PSP and PS1", "PSP e PS1", "PSP et PS1", "PSP y PS1", "PSP und PS1", "PSP e PS1"},
	[W_LOCKED] = {"System, Read Only", "Sistema, sola lettura", "Système, lecture seule", "Sistema, solo lectura", "System, nur lesen", "Sistema, só leitura"},
	[W_FREE_OF] = {"free", "liberi", "libres", "libres", "frei", "livres"},
	[W_EMPTY] = {"There is nothing here", "Qui non c'è niente", "Il n'y a rien ici", "Aquí no hay nada", "Hier ist nichts", "Não há nada aqui"},
	[W_TOO_MANY] = {"Too many files: the first %d are shown", "Troppi file: si vedono i primi %d", "Trop de fichiers : les %d premiers sont affichés", "Demasiados archivos: se ven los primeros %d", "Zu viele Dateien: die ersten %d werden gezeigt", "Arquivos demais: aparecem os primeiros %d"},
	[W_OPEN] = {"Open", "Apri", "Ouvrir", "Abrir", "Öffnen", "Abrir"},
	[W_MARK] = {"Select", "Seleziona", "Sélectionner", "Seleccionar", "Auswählen", "Selecionar"},
	[W_UNMARK] = {"Deselect", "Togli la selezione", "Désélectionner", "Quitar selección", "Abwählen", "Tirar a seleção"},
	[W_MARK_ALL] = {"Select All", "Seleziona tutto", "Tout sélectionner", "Seleccionar todo", "Alle auswählen", "Selecionar tudo"},
	[W_MARK_NONE] = {"Deselect All", "Deseleziona tutto", "Tout désélectionner", "Quitar todo", "Alle abwählen", "Tirar tudo"},
	[W_COPY] = {"Copy", "Copia", "Copier", "Copiar", "Kopieren", "Copiar"},
	[W_MOVE] = {"Cut", "Taglia", "Couper", "Cortar", "Ausschneiden", "Recortar"},
	[W_PASTE] = {"Paste Here", "Incolla qui", "Coller ici", "Pegar aquí", "Hier einfügen", "Colar aqui"},
	[W_DELETE] = {"Delete", "Elimina", "Supprimer", "Eliminar", "Löschen", "Apagar"},
	[W_RENAME] = {"Rename", "Rinomina", "Renommer", "Renombrar", "Umbenennen", "Renomear"},
	[W_NEW_FOLDER] = {"New Folder", "Nuova cartella", "Nouveau dossier", "Nueva carpeta", "Neuer Ordner", "Nova pasta"},
	[W_DETAILS] = {"Details", "Dettagli", "Détails", "Detalles", "Details", "Detalhes"},
	[W_SORT] = {"Sort", "Ordina", "Trier", "Ordenar", "Sortieren", "Ordenar"},
	[W_CLOSE] = {"Close", "Chiudi", "Fermer", "Cerrar", "Schließen", "Fechar"},
	[W_MORE] = {"More...", "Altro...", "Plus...", "Más...", "Mehr...", "Mais..."},
	[W_BY_NAME] = {"By Name", "Per nome", "Par nom", "Por nombre", "Nach Name", "Por nome"},
	[W_BY_DATE] = {"Newest First", "Prima i più recenti", "Les plus récents", "Más recientes", "Neueste zuerst", "Mais recentes"},
	[W_BY_SIZE] = {"Largest First", "Prima i più grandi", "Les plus gros", "Más grandes", "Größte zuerst", "Maiores"},
	[W_BY_KIND] = {"By Kind", "Per tipo", "Par type", "Por tipo", "Nach Art", "Por tipo"},
	[W_MARKED] = {"selected", "selezionati", "sélectionnés", "seleccionados", "ausgewählt", "selecionados"},
	[W_READY_COPY] = {"to copy", "da copiare", "à copier", "para copiar", "zu kopieren", "para copiar"},
	[W_READY_MOVE] = {"to move", "da spostare", "à déplacer", "para mover", "zu verschieben", "para mover"},
	[W_ASK_DELETE] = {"There is no bin: what is deleted is gone for good.", "Non c'è un cestino: quello che elimini è perso per sempre.", "Il n'y a pas de corbeille : ce qui est supprimé est perdu.", "No hay papelera: lo que se elimina se pierde para siempre.", "Es gibt keinen Papierkorb: Gelöschtes ist endgültig weg.", "Não há lixeira: o que é apagado se perde para sempre."},
	[W_ASK_DELICATE] = {"This belongs to the system, the apps or the plugins. Without it something may stop working, and there is no bin.", "Appartiene al sistema, alle app o ai plugin. Senza, qualcosa può smettere di funzionare, e non c'è un cestino.", "Ceci appartient au système, aux applis ou aux plugins. Sans cela, quelque chose peut ne plus marcher, et il n'y a pas de corbeille.", "Es del sistema, de las aplicaciones o de los plugins. Sin esto algo puede dejar de funcionar, y no hay papelera.", "Das gehört zum System, zu Apps oder Plugins. Ohne es kann etwas nicht mehr funktionieren, und es gibt keinen Papierkorb.", "Isto é do sistema, dos aplicativos ou dos plugins. Sem isto algo pode parar de funcionar, e não há lixeira."},
	[W_YES_DELETE] = {"Delete", "Elimina", "Supprimer", "Eliminar", "Löschen", "Apagar"},
	[W_CANCEL] = {"Cancel", "Annulla", "Annuler", "Cancelar", "Abbrechen", "Cancelar"},
	[W_OK] = {"OK", "OK", "OK", "OK", "OK", "OK"},
	[W_STOP] = {"Stop", "Ferma", "Arrêter", "Parar", "Stopp", "Parar"},
	[W_DOING_COPY] = {"Copying", "Copio", "Copie", "Copiando", "Kopieren", "Copiando"},
	[W_DOING_MOVE] = {"Moving", "Sposto", "Déplacement", "Moviendo", "Verschieben", "Movendo"},
	[W_DOING_DELETE] = {"Deleting", "Elimino", "Suppression", "Eliminando", "Löschen", "Apagando"},
	[W_COUNTING] = {"Counting the files", "Conto i file", "Comptage des fichiers", "Contando los archivos", "Dateien werden gezählt", "Contando os arquivos"},
	[W_NAME] = {"Name", "Nome", "Nom", "Nombre", "Name", "Nome"},
	[W_IN] = {"In", "In", "Dans", "En", "In", "Em"},
	[W_SIZE] = {"Size", "Dimensione", "Taille", "Tamaño", "Größe", "Tamanho"},
	[W_CHANGED] = {"Changed", "Modificato", "Modifié", "Modificado", "Geändert", "Modificado"},
	[W_HOLDS] = {"Files and folders", "File e cartelle", "Fichiers et dossiers", "Archivos y carpetas", "Dateien und Ordner", "Arquivos e pastas"},
	[W_R_FAILED] = {"It did not work. What was done until then stays.", "Non ha funzionato. Quello fatto fino a lì resta.", "Cela n'a pas marché. Ce qui était fait reste.", "No funcionó. Lo hecho hasta ahí se queda.", "Es hat nicht geklappt. Was bis dahin fertig war, bleibt.", "Não funcionou. O que já foi feito fica."},
	[W_R_STOPPED] = {"Stopped. What was done until then stays; no file is left half written.", "Fermato. Quello fatto fino a lì resta; nessun file è rimasto a metà.", "Arrêté. Ce qui était fait reste ; aucun fichier n'est à moitié écrit.", "Detenido. Lo hecho se queda; ningún archivo quedó a medias.", "Gestoppt. Was fertig war, bleibt; keine Datei ist halb geschrieben.", "Parado. O que foi feito fica; nenhum arquivo ficou pela metade."},
	[W_R_INSIDE] = {"A folder cannot go inside itself.", "Una cartella non può andare dentro se stessa.", "Un dossier ne peut pas aller dans lui-même.", "Una carpeta no puede ir dentro de sí misma.", "Ein Ordner kann nicht in sich selbst liegen.", "Uma pasta não pode ir para dentro dela mesma."},
	[W_R_ROOM] = {"There is not enough room there.", "Lì non c'è abbastanza spazio.", "Il n'y a pas assez de place.", "No hay espacio suficiente.", "Dort ist nicht genug Platz.", "Não há espaço suficiente."},
	[W_R_LONG] = {"The path is too long.", "Il percorso è troppo lungo.", "Le chemin est trop long.", "La ruta es demasiado larga.", "Der Pfad ist zu lang.", "O caminho é longo demais."},
	[W_R_SYSTEM] = {"This is a system partition: it can only be read.", "È una partizione di sistema: si può solo leggere.", "C'est une partition système : lecture seule.", "Es una partición del sistema: solo se puede leer.", "Das ist eine Systempartition: nur lesen.", "É uma partição do sistema: só leitura."},
	[W_R_VITAL] = {"The console needs this where it is: it is not deleted, moved or renamed from here.", "Alla console serve lì dov'è: da qui non si elimina, non si sposta e non si rinomina.", "La console en a besoin à cet endroit : ni suppression, ni déplacement, ni nouveau nom.", "La consola lo necesita donde está: desde aquí no se elimina, ni se mueve, ni se renombra.", "Die Konsole braucht das genau dort: Löschen, Verschieben und Umbenennen gehen hier nicht.", "O console precisa disto onde está: daqui não se apaga, não se move e não se renomeia."},
	[W_R_NAME] = {"This name cannot be used. Not allowed: / \\ : * ? \" < > |", "Questo nome non va bene. Non sono ammessi: / \\ : * ? \" < > |", "Ce nom est impossible. Interdits : / \\ : * ? \" < > |", "Ese nombre no sirve. No se admiten: / \\ : * ? \" < > |", "Dieser Name geht nicht. Nicht erlaubt: / \\ : * ? \" < > |", "Esse nome não serve. Não são aceitos: / \\ : * ? \" < > |"},
	[W_R_TAKEN] = {"There is already something with this name.", "C'è già qualcosa con questo nome.", "Ce nom est déjà pris.", "Ya hay algo con ese nombre.", "Diesen Namen gibt es schon.", "Já existe algo com esse nome."},
	[W_NOT_TEXT] = {"This file is not a text.", "Questo file non è un testo.", "Ce fichier n'est pas un texte.", "Este archivo no es un texto.", "Diese Datei ist kein Text.", "Este arquivo não é um texto."},
	[W_NOT_HERE] = {"The explorer opens folders and texts. For pictures, music, videos, archives and VPK there is the File Manager app, or VitaShell.", "Esplora Risorse apre cartelle e testi. Per immagini, musica, video, archivi e VPK c'è l'app File Manager, oppure VitaShell.", "L'explorateur ouvre dossiers et textes. Pour images, musique, vidéos, archives et VPK, il y a l'appli File Manager, ou VitaShell.", "El explorador abre carpetas y textos. Para imágenes, música, vídeos, archivos comprimidos y VPK está la app File Manager, o VitaShell.", "Der Explorer öffnet Ordner und Texte. Für Bilder, Musik, Videos, Archive und VPK gibt es die App File Manager oder VitaShell.", "O explorador abre pastas e textos. Para imagens, música, vídeos, compactados e VPK há o app File Manager, ou o VitaShell."},
	[W_CUT_TEXT] = {"Only the beginning is shown", "Si vede solo l'inizio", "Seul le début est affiché", "Solo se ve el principio", "Nur der Anfang wird gezeigt", "Só aparece o começo"},
};
const char *word(int what, int language) {
	if (what < 0 || what >= W_COUNT) return "";
	const char *w = TABLE[what][language >= 0 && language < LANGUAGES ? language : ENGLISH];
	return w ? w : TABLE[what][ENGLISH];
}
int words_for(int console) {
	switch (console) {
	case 2: return FRENCH;
	case 3: return SPANISH;
	case 4: return GERMAN;
	case 5: return ITALIAN;
	case 7: case 17: return PORTUGUESE;
	}
	return ENGLISH;
}
const char *entry_name(int console) {
	static const char *const NAME[] = {"ファイルエクスプローラー", "File Explorer", "Explorateur de fichiers", "Explorador de archivos", "Datei-Explorer", "Esplora Risorse", "Verkenner", "Explorador de ficheiros", "Проводник", "파일 탐색기", "檔案總管", "文件资源管理器", "Resurssienhallinta", "Utforskaren", "Stifinder", "Filutforsker", "Eksplorator plików", "Explorador de arquivos", "File Explorer", "Dosya Gezgini"};
	return NAME[console >= 0 && console < (int)(sizeof NAME / sizeof *NAME) ? console : 1];
}
