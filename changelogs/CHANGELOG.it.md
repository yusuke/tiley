# Registro delle modifiche

## [Unreleased]

## [5.3.4] - 2026-12-19

### Corretto

- Facendo clic sull'icona nella barra dei menu, la finestra di Tiley poteva aprirsi accanto al Dock invece che sotto l'icona.

## [5.3.3] - 2026-12-19

### Aggiunto

- Interruttore «Consenti aree sovrapposte» in Impostazioni → Griglia, sotto Spaziatura. Quando è attivo, le aree trascinate sulla griglia durante la modifica di un layout possono sovrapporsi a quelle esistenti. È disattivato per impostazione predefinita. Disattivarlo in seguito non modifica i layout già salvati con aree sovrapposte.

## [5.3.2] - 2026-09-15

### Corretto

- Le scorciatoie globali di layout potevano spostare l'ultima finestra sistemata da Tiley invece della finestra attiva. Dalla versione 5.3.0 la ricerca della finestra di destinazione riutilizzava l'elenco delle finestre dell'ultima apertura della finestra di Tiley, e quell'elenco non viene più aggiornato dopo la chiusura. Ora le scorciatoie globali controllano l'elenco attuale delle finestre.

## [5.3.1] - 2026-09-12

### Corretto

- La scorciatoia globale «Mostra Tiley» non poteva essere cancellata o modificata in modo affidabile. Cancellandola veniva registrato il valore interno «nessuna scorciatoia» (il cui codice tasto coincide con quello di `A`) come una semplice `A`, quindi la normale digitazione apriva Tiley. Inoltre, uscire dalla finestra delle impostazioni in qualsiasi modo diverso dal pulsante Indietro — clic sull'icona nella barra dei menu, passaggio a un'altra app, chiusura della finestra o «Esci da Tiley» — scartava silenziosamente tutte le modifiche non salvate, così la scorciatoia precedente restava attiva e in UserDefaults. Ora una scorciatoia cancellata non viene registrata e le modifiche vengono salvate in qualunque modo si esca dalle impostazioni.

## [5.3.0] - 2026-09-11

### Corretto

- Avviando Tiley come elemento di login con «Mostra icona nel Dock» disattivato, l'icona poteva comunque essere registrata nel Dock. Il bundle dell'app ora si dichiara come applicazione della barra dei menu (`LSUIElement`), quindi il processo parte senza riquadro nel Dock e si promuove ad app normale solo quando l'icona del Dock è attiva. In precedenza partiva come app normale e passava alla policy accessoria un istante dopo, troppo tardi durante il login mentre il Dock stava ancora registrando le app. Il riquadro del Dock viene ora rimosso anche quando l'app continua a funzionare fuori dalla cartella Applicazioni dopo aver rifiutato lo spostamento.
- Durante la modifica di un preset di layout con slot già assegnati ad app, il numero mostrato nel rettangolo trascinato (e il suo colore) era maggiore di uno: gli slot assegnati venivano conteggiati anche se mostrano un'icona invece di un numero. Le anteprime di trascinamento e hover ora usano la stessa numerazione dei rettangoli confermati.
- Tiley eseguiva una scansione completa di Accessibilità su tutte le finestre aperte (più una query dell'elenco finestre al WindowServer) a ogni cambio di focus o di finestra in qualsiasi applicazione — anche quando la funzione di raggruppamento finestre non era affatto in uso. L'aggiornamento dei badge ora termina immediatamente quando non esistono né gruppi collegati né candidati di gruppo in sospeso, e gli eventi di cambio focus vengono accorpati, così un singolo cambio di finestra (che genera sia la notifica di Accessibilità della finestra con focus sia quella della finestra principale) provoca al massimo un aggiornamento invece di due. Questo elimina il carico costante di CPU/IPC durante i normali cambi di applicazione.
- L'overlay di Tiley rileggeva da disco i metadati dello sfondo e la configurazione del Dock a ogni passata di rendering SwiftUI: la plist dello Store degli sfondi veniva rianalizzata fino a quattro volte per passata (e il file dello sfondo riaperto per leggerne le dimensioni in pixel), e quando un bordo del Dock era visibile venivano ricaricati ogni volta anche la plist del Dock e tutte le icone delle sue app — I/O su disco sincrono sul thread principale alla frequenza dei movimenti del mouse. Le informazioni di visualizzazione dello sfondo ora vengono memorizzate nella cache per schermo e invalidate quando cambia lo sfondo o la configurazione degli schermi, e il contenuto del Dock viene letto una sola volta a ogni apertura della finestra.
- Trascinare una selezione sulla griglia ricostruiva l'overlay di anteprima dello schermo a ogni evento del mouse: ogni movimento ricreava l'intera hosting view SwiftUI dell'overlay anche quando le celle evidenziate non erano cambiate. Ora l'anteprima si aggiorna solo quando la selezione si sposta davvero su un'altra cella, e l'overlay riutilizza una singola hosting view invece di ricostruirla — eliminando il picco di CPU durante il trascinamento (lo stesso riutilizzo vale per le anteprime di hover dei preset, di ridimensionamento e della griglia delle impostazioni).
- Spostare o ridimensionare un gruppo di finestre collegate eseguiva il polling a 120 Hz con chiamate di Accessibilità sincrone, incluse fino a tre andate e ritorni di verifica e correzione per finestra follower a ogni tick durante il ridimensionamento, e cercava le finestre con scansioni lineari centinaia di volte al secondo. Il polling ora funziona a 60 Hz con una sola passata di verifica per tick (la correzione al rilascio fissa comunque le posizioni finali), le ricerche delle finestre usano un indice O(1), e alle app follower viene assegnato un breve timeout di messaggistica di Accessibilità durante il trascinamento, così una singola app occupata non può più bloccare Tiley a metà trascinamento.
- Con gruppi collegati o badge di raggruppamento attivi, le operazioni sui gruppi rileggevano le posizioni delle finestre molto più spesso del necessario: formare, sciogliere o riconvalidare un gruppo scansionava la posizione di ogni finestra aperta tramite letture di Accessibilità sincrone più volte per evento (un singolo clic su una finestra accoppiata poteva innescare da sei a otto scansioni complete), e gli aggiornamenti dei badge scansionavano tutte le finestre a ogni cambio di focus. Tutti questi percorsi ora leggono solo le finestre effettivamente coinvolte (membri del gruppo e candidati ai badge), quindi il traffico di Accessibilità per evento non cresce più con il numero totale di finestre aperte.
- L'applicazione di un layout non blocca più l'app. La sequenza di spostamento delle finestre (che attende deliberatamente tra i passaggi di Accessibilità per avere la meglio sulle app che ripristinano la posizione) veniva eseguita in serie sul thread principale: un preset a quattro finestre bloccava Tiley per 200 ms o più, oltre a circa 100 ms per app per la sequenza di portamento in primo piano. Gli spostamenti ora avvengono su thread in background con le finestre indipendenti mosse in parallelo, le attese del portamento in primo piano non bloccano più il thread principale, e le applicazioni ripetute rapide vengono accodate mantenendo l'ordine. La temporizzazione dei passaggi di Accessibilità per finestra è invariata.
- La ricerca finestra→Space emetteva una query al WindowServer per finestra a ogni aggiornamento dell'elenco finestre (cioè dopo ogni cambio di app). Le assegnazioni di Space ora hanno una cache di breve durata (massimo cinque secondi, scartata ai cambi di Space), e il monitor dei gruppi divisi tra Spaces — che aggira volutamente la cache — controlla ogni due secondi invece di ogni secondo.
- Le righe della barra laterale risolvevano i loro partner di collegamento di gruppo con scansioni lineari e query di bundle per riga a ogni passata di rendering, e un difetto della cache faceva sì che la ricerca del nome dell'app usata dal campo di ricerca rileggesse l'Info.plist dal disco a ogni uso per la maggior parte delle app (il risultato negativo non veniva mai salvato). La risoluzione dei partner ora termina subito per le finestre senza collegamenti e usa ricerche indicizzate, ed entrambe le cache dei nomi salvano anche i risultati negativi.
- La prima pressione di cambio finestra dopo l'apertura dell'overlay e la risoluzione del target su alcuni percorsi eseguivano ancora un'enumerazione di Accessibilità completa e sincrona di tutte le finestre aperte sul thread principale — uno stallo di oltre 100 ms con molte finestre. Entrambi ora riutilizzano l'elenco già allineato all'ordine reale delle finestre al momento dell'apertura, ricorrendo a una cattura sincrona solo quando non esiste alcun elenco (primo avvio); l'aggiornamento autoritativo in background riconcilia pochi istanti dopo.
- Nelle configurazioni multi-display, ogni schermo che non ospita l'icona di stato della barra dei menu ricampionava lo sfondo a ogni passata di rendering per scegliere il colore del testo della barra dei menu in miniatura — rasterizzando l'immagine e calcolando un istogramma di circa 50.000 pixel per passata. Il colore campionato ora viene memorizzato nella cache per schermo e ricalcolato solo quando cambia lo sfondo o la configurazione degli schermi.
- Con collegamenti satellite registrati, ogni evento di spostamento o ridimensionamento di qualsiasi finestra interrogava Launch Services una volta per ogni bundle di app registrato prima ancora di verificare se la finestra spostata facesse parte di una coppia — ripetuto molte volte al secondo durante qualsiasi trascinamento di finestra. Il controllo di pertinenza ora viene eseguito per primo con confronti di ID economici, e la ricerca del bundle avviene solo per gli eventi che coinvolgono davvero una coppia collegata.
- I pulsanti a discesa della barra delle azioni (sposta su display / ridimensiona) forzavano un ridisegno AppKit completo a ogni passata di aggiornamento SwiftUI — alla frequenza di hover o pressione tasti — e ogni ridisegno ricolorava le immagini SF Symbol copiando e ri-renderizzando i bitmap. Ora i pulsanti si ridisegnano solo quando cambia un input effettivamente usato dal disegno, e le immagini dei simboli colorate vengono memorizzate nella cache per simbolo, dimensione, tinta e aspetto (i cambi di tema continuano a renderizzare colori aggiornati).
- I pannelli dei badge di raggruppamento venivano completamente ri-renderizzati a ogni aggiornamento dei badge — ogni aggiornamento ricostruiva l'albero delle viste SwiftUI di ciascun badge e reimpostava la posizione del pannello anche quando nulla era cambiato. I badge ora si confrontano con lo stato precedente e saltano il re-rendering quando posizione, stato e flag di hover sono tutti invariati.
- Le azioni di massa sulle finestre (spostare tutte le finestre di un'app o di un intero schermo su un altro display, chiudere più finestre, nascondere app) pianificavano un aggiornamento completo dell'elenco finestre per ogni finestra coinvolta. Ora vengono raggruppate in un unico aggiornamento differito, così il costo post-azione resta costante indipendentemente dal numero di finestre coinvolte.
- Ogni avvio dalla cartella Applicazioni lanciava in modo sincrono `hdiutil info` (che può richiedere centinaia di millisecondi) sul thread principale per verificare se un'immagine disco di Tiley fosse ancora montata — e, quando la trovava, eseguiva un secondo `hdiutil` solo per risolvere un percorso che la prima interrogazione aveva già restituito. Il rilevamento ora viene eseguito in background e torna sul thread principale solo quando un'immagine montata viene effettivamente trovata; la seconda interrogazione ridondante è stata eliminata, e anche la pulizia di espulsione/cestino dopo il riavvio non blocca più l'avvio.
- La finestra delle impostazioni risolveva di nuovo le impronte identificative dei display collegati e ricostruiva il set di preset predefiniti a ogni passata di rendering — a ogni tick durante il trascinamento degli slider della griglia. Entrambi sono ora memoizzati e ricalcolati solo quando la configurazione degli schermi o la dimensione della griglia cambia davvero.
- Modificare un preset (rinominare, assegnare app, modificare rettangoli) annullava e ri-registrava tutte le scorciatoie globali dei preset a ogni cambiamento, e anche il riordino lo faceva. Ora le scorciatoie vengono ri-registrate solo quando una modifica tocca davvero le scorciatoie di un preset; riordino e nuovi preset lo saltano del tutto.
- Con il log di debug attivo, ogni riga apriva, aggiungeva e chiudeva il file di log — rendendo i percorsi ad alta frequenza vincolati dall'I/O proprio mentre venivano misurati. L'handle del file ora viene aperto una volta e riutilizzato.
- Il pulsante di ridimensionamento della barra laterale leggeva la posizione della finestra con una chiamata di Accessibilità sincrona all'app di destinazione — e ne cercava l'icona — a ogni passaggio di rendering SwiftUI (ogni hover, tasto premuto o hover su un preset, una volta per schermo). Un'app di destinazione occupata poteva bloccare l'overlay a ogni passaggio. Ora la posizione viene letta una sola volta all'apertura effettiva del menu di ridimensionamento, l'icona proviene dalla cache per finestra e l'elenco dei preset di dimensione adatti allo schermo viene memorizzato per dimensione dello schermo.
- Ogni inizio di trascinamento sulla griglia — e ogni uscita e rientro del puntatore — distruggeva la finestra di anteprima del layout a schermo intero e ne creava una nuova (un nuovo NSWindow con la sua hosting view e un backing store grande quanto lo schermo); inoltre, trascinando fuori dalla griglia, ogni evento del mouse riscriveva lo stato del preset selezionato e faceva ri-renderizzare l'overlay su tutti gli schermi alla frequenza degli eventi del mouse. La finestra di anteprima ora resta viva finché l'interfaccia di Tiley è aperta e viene rilasciata solo alla chiusura dell'overlay o al cambio di configurazione degli schermi; il trascinamento fuori dalla griglia segnala la transizione una sola volta e le scritture di selezione preset senza cambiamenti vengono saltate.
- Il livello modello interrogava Launch Services per icone delle app e identificatori di bundle a ogni passaggio di rendering SwiftUI e a ogni cambio di cella (anteprima delle finestre del mini-desktop, anteprima del layout in tempo reale e hover sui preset, che scorreva due volte tutte le finestre aperte), e poiché ogni interrogazione restituiva un nuovo oggetto icona, le viste di anteprima non potevano mai essere riconosciute come invariate. Queste interrogazioni passano ora da una cache per processo (svuotata alla chiusura del processo), così input identici producono valori identici e le viste saltano il re-render; la finestra di anteprima non richiede più di essere portata in primo piano a ogni cambio di cella.
- Tiley osserva tutte le finestre per spostamenti e ridimensionamenti così da offrire i badge «forma gruppo», e a ogni evento rileggeva posizione e dimensione della finestra con due chiamate di Accessibilità sincrone all'app — per poi scartare il risultato. Trascinare qualsiasi finestra in qualsiasi app costava quindi due round-trip per evento verso l'app trascinata. Quella lettura è stata eliminata; le notifiche di cambio finestra attiva e finestra principale (entrambe emesse per un singolo clic) ora eseguono il collegamento di sollevamento una volta invece di due, e le notifiche a livello di app vengono registrate una volta per app invece che una per finestra.
- Ogni cambio di applicazione (Cmd-Tab o clic in un'altra app) eseguiva una query della lista finestre al WindowServer più un riordinamento completo della lista finestre in cache di Tiley il cui risultato non veniva mai mostrato (l'overlay riallinea la cache appena si apre), e 200 ms dopo inviava una query di Accessibilità sincrona all'app appena attivata anche in assenza di gruppi di finestre — così un'app che non rispondeva poteva bloccare Tiley per i sei secondi del timeout predefinito. Il riallineamento ridondante è stato rimosso, il controllo dei gruppi avviene ora prima di qualsiasi chiamata di Accessibilità, il flag del permesso di accessibilità viene scritto solo quando cambia davvero, e Tiley imposta ora un timeout di Accessibilità di un secondo per l'intero processo, così un'app bloccata non può più fermarlo per secondi.
- Al rilascio di una finestra dopo averla spostata o ridimensionata — in qualsiasi app — Tiley rileggeva posizione e dimensione di tutte le finestre aperte con chiamate di Accessibilità sincrone (due per finestra, sul thread principale) per verificare se la finestra spostata ora ne toccasse un'altra. Con 30–40 finestre erano 60–80 round-trip per trascinamento, e lo stesso passaggio poteva eseguirsi due volte per gesto. Il rilevamento ora legge solo le finestre spostate più le finestre a schermo i cui limiti attuali sono nelle loro vicinanze (individuate con una singola interrogazione della lista finestre), e il timer di assestamento viene riarmato invece di essere ricreato a ogni evento di spostamento.
- Dopo l'applicazione di un layout, le finestre appena posizionate da Tiley venivano talvolta trattate come se l'utente le avesse trascinate a mano: le notifiche di spostamento di Accessibilità inviate in ritardo dalle app arrivavano dopo la fine della soppressione degli spostamenti propri di Tiley, il che eseguiva il controllo di adiacenza per gli spostamenti manuali su tutte le finestre a schermo e mostrava badge "forma gruppo" tra una finestra posizionata e una finestra non correlata dietro di essa il cui bordo coincideva per caso — così un bordo appena raggruppato poteva mostrare un badge di collegamento in più. Tiley ora registra i frame delle finestre che posiziona, così quelle notifiche tardive vengono riconosciute come eco dei propri spostamenti.
- Diverse piccole operazioni per passaggio di rendering della finestra overlay venivano ripetute a ogni hover, tasto premuto o trascinamento, una volta per schermo: il nome di ogni schermo veniva richiesto di nuovo al driver del display per le intestazioni della barra laterale, i metadati dello sfondo e lo schermo in anteprima venivano risolti da tre a quattro volte, il preset in modifica e quello sotto il cursore venivano cercati fino a nove volte ciascuno per alimentare la griglia, ogni miniatura di preset riesaminava tutti i suoi rettangoli per ogni cella e, non appena esisteva un gruppo di finestre o una coppia satellite, ogni riga della barra laterale ricostruiva le proprie tabelle di ricerca per i badge di collegamento. Ora i nomi degli schermi sono memorizzati, gli input di schermo / sfondo / preset vengono risolti una volta per passaggio, la barra laterale costruisce le tabelle di collegamento una sola volta e le condivide tra le righe, e le miniature dei preset confrontano i propri input e saltano il rendering quando nulla è cambiato.
- L'overlay poteva restare sullo schermo dopo un clic sulla finestra di un'altra app. Su macOS 14 e successivi il sistema può rifiutare di rendere Tiley l'app attiva quando la scorciatoia viene premuta subito dopo un'interazione con un'altra app (ad esempio subito dopo aver fatto clic su un'altra finestra per chiudere l'overlay precedente); l'overlay era quindi visibile senza che Tiley fosse attiva, così un clic altrove non produceva mai la disattivazione che lo nasconde. Ora Tiley verifica l'attivazione poco dopo aver mostrato l'overlay e la ritenta e — se viene ancora rifiutata — un clic fuori dalle finestre di Tiley nasconde direttamente l'overlay.
- Ogni acquisizione della lista finestre (eseguita in background dopo ogni cambio di app e a ogni apertura dell'overlay) effettuava tre o quattro round-trip di Accessibilità separati per finestra — sottoruolo, posizione, dimensione e poi il titolo — e, per ogni finestra, recuperava di nuovo l'elenco delle app in esecuzione, creava un nuovo elemento applicazione di Accessibilità e rienumerava gli schermi. Copiava inoltre due volte l'elenco delle finestre a schermo solo per verificare Show Desktop / Mission Control. Ora gli attributi di ogni finestra vengono letti in un unico round-trip, l'elenco delle app, gli elementi applicazione e l'elenco degli schermi vengono raccolti una volta per acquisizione, e le due verifiche condividono una sola copia dell'elenco finestre.
- Le operazioni sui gruppi di finestre ripetevano lo stesso lavoro più volte per ogni azione dell'utente: sciogliere un gruppo attivava una riconvalida completa di tutti gli altri gruppi (rileggendo il frame di ogni membro tramite Accessibilità) più un aggiornamento dei badge, e il ricollegamento dei satelliti o una divisione di Space scioglieva due o più gruppi di seguito — così un solo clic su una finestra accoppiata poteva eseguire quattro o cinque aggiornamenti dei badge e sette o otto interrogazioni della lista finestre; collegamento, scollegamento, scadenza dei candidati e finestre distrutte eseguivano ciascuno un proprio aggiornamento immediato; l'applicazione di un layout scollegava le adiacenze ai bordi dello schermo una alla volta con un aggiornamento completo ogni volta; e un singolo clic raggiungeva il gestore di sollevamento del gruppo fino a tre volte. Ora gli scioglimenti multipli riconvalidano una volta alla fine, gli aggiornamenti finali vengono raggruppati nel ciclo successivo del run loop, la riconvalida passa all'aggiornamento i frame già letti, lo scollegamento pre-layout divide il gruppo una sola volta senza aggiornamenti intermedi e le ripetute richieste di sollevamento per la stessa finestra entro 100 ms vengono scartate.
- Un unico contatore di versione guidava tutte le viste dell'overlay dipendenti dalla lista finestre e veniva incrementato sia per i cambi di selezione sia per quelli della lista: una singola apertura dell'overlay lo faceva avanzare quattro o cinque volte, ogni clic nella barra laterale due volte, e ogni incremento svuotava anche la cache per app della barra laterale (icona, ID bundle, nome originale), così il rendering successivo risolveva di nuovo l'app di ogni riga tramite Launch Services e rileggeva il suo Info.plist. L'aggiornamento in background che arriva dopo l'apertura ripubblicava inoltre la lista anche quando era identica a quella già mostrata. Ora i cambi di selezione fanno avanzare un contatore separato osservato solo dalle viste dipendenti dalla selezione, la cache per app viene invalidata solo quando l'insieme delle app cambia davvero, e un aggiornamento che produce la stessa lista non la ripubblica più.
- Diverse azioni di gruppo bloccavano ancora il thread principale con la sequenza sincrona di spostamento delle finestre (che attende deliberatamente tra i passaggi di Accessibilità): riempire un gruppo fino al bordo dello schermo attendeva almeno 50 ms per membro, scambiare due finestre e uniformarne le dimensioni altrettanto, e ogni cambio di satellite ripristinava la posizione dell'ancora — più fino a quattro verifiche di deriva — allo stesso modo, così un clic su un badge o un cambio di satellite poteva bloccare Tiley per 100–250 ms (fino a un secondo se un'app rifiuta il frame). Anche confermare una singola finestra con Invio pompava il run loop per 50 ms, e confermare verso un'app nascosta lasciava l'overlay sullo schermo durante l'attesa di 150 ms per mostrarla. Ora questi spostamenti vengono eseguiti su thread in background con lo stato del gruppo aggiornato quando atterrano (e la soppressione del collegamento di gruppo mantenuta fino ad allora invece di 0,1 s fissi), la conferma della singola finestra sospende invece di pompare, e le finestre di Tiley lasciano lo schermo prima dell'attesa di visualizzazione.
- Dopo aver uniformato le altezze (o le larghezze) di due finestre collegate, trascinarne una poteva lasciare la coppia disallineata quando l'app segnalava il trascinamento come spostamento e ridimensionamento simultanei (come fa macOS quando annulla l'affiancamento di una finestra che riempiva lo schermo): alla partner viene chiesto di seguire la traslazione perpendicolare, ma alcune app la ignorano, e lo scatto al rilascio che dovrebbe riallineare i bordi condivisi decideva se fossero "condivisi" in base a cache che la precedente risoluzione di spazi/sovrapposizioni aveva appena sovrascritto con il frame reale della partner — concludendo quindi che non lo erano e lasciando il disallineamento. Ora i bordi condivisi vengono registrati all'inizio del trascinamento e lo scatto al rilascio usa quella registrazione.
- Passare il puntatore su una riga della barra laterale delle finestre dell'overlay rivalutava l'intero corpo dell'overlay su quello schermo — la composizione dello schermo, la griglia con le finestre in miniatura, ogni riga di preset e la barra dei suggerimenti — perché lo stato di hover delle righe risiedeva nella vista di primo livello. L'elenco delle righe della barra laterale è ora una vista a sé che possiede quello stato di hover, così spostare il puntatore lungo l'elenco ridisegna solo le righe.
- Altri due costi per rendering nell'overlay: spostare il puntatore sulla griglia riconfrontava ogni cella di base (fino a 144, ciascuna scorrendo le selezioni) perché la cella sotto il cursore era un input dell'intera griglia di celle, e ogni rivalutazione del corpo dell'overlay — un hover su un preset, un cambio di selezione, un tasto premuto — ricostruiva da zero l'elenco delle righe della barra laterale e le sue tabelle di ricerca dei collegamenti anche se i loro input non erano cambiati. Le celle di base sono ora una vista separata confrontata per valore con il riempimento di hover disegnato come singolo overlay, e le righe della barra laterale e le tabelle di ricerca sono memorizzate in base alla lista finestre, al testo di ricerca, agli Space, alla configurazione degli schermi e allo stato dei gruppi.
- Il percorso della scorciatoia portava con sé diversi piccoli costi a ogni pressione o chiusura: le build di rilascio chiedevano a Launch Services a ogni pressione se fosse in esecuzione una build di debug (il flag è già mantenuto dagli osservatori di avvio/terminazione), il gestore passava per un task prima di aprire l'overlay, ogni chiusura smontava e registrava di nuovo la scorciatoia principale invariata e ricostruiva il risolutore di impronte dei display (che legge produttore/modello/seriale di ogni display), e il passaggio successivo all'apertura copiava la lista delle finestre a schermo sul thread principale per rilevare Show Desktop / Mission Control e poi leggeva la posizione della finestra di destinazione con una chiamata di Accessibilità sincrona resa ridondante dall'aggiornamento autorevole. Ora la pressione apre direttamente l'overlay, la scorciatoia principale resta registrata tra le chiusure, il risolutore è memorizzato in base alla configurazione degli schermi, il controllo di Exposé viene eseguito fuori dal thread principale e la lettura di Accessibilità ridondante è stata rimossa.
- Scorrere la finestra di destinazione (Tab, frecce o un clic nella barra laterale) allocava a ogni passo una nuova finestra di anteprima a schermo intero anche quando la destinazione restava sullo stesso schermo, forzava due commit sincroni di Core Animation per passo e leggeva due volte tramite Accessibilità la posizione di ogni finestra che la copriva. Ora la finestra di anteprima viene riutilizzata quando lo schermo corrisponde, l'animazione di spostamento parte semplicemente un frame dopo invece di forzare un commit, e ogni finestra che copre viene letta una sola volta.
- Il primo frame dell'overlay dopo un cambio di sfondo, un passaggio chiaro/scuro (sfondi dinamici), un cambio di schermo o l'avvio decodificava la miniatura dello sfondo di ogni schermo — 30–150 ms per schermo con un HEIC grande — e leggeva i metadati dello Store degli sfondi sul thread principale proprio in quel frame. Entrambi vengono ora preparati in background non appena cambiano lo sfondo o la configurazione degli schermi (e all'avvio), così il primo frame dell'overlay li trova pronti.
- Uno sfondo scelto in Impostazioni di Sistema non compariva negli schermi in miniatura dell'overlay finché il pannello Sfondo non veniva chiuso. macOS invia la notifica di cambio dell'immagine della scrivania prima che Impostazioni di Sistema abbia scritto la nuova scelta nello Store degli sfondi, così Tiley leggeva — e memorizzava — lo sfondo precedente; e con un'immagine personalizzata lasciava che la miniatura (obsoleta) dello Store prevalesse sul percorso reale dell'immagine. Ora Tiley preferisce il percorso reale per le immagini personalizzate, osserva il file dello Store e risolve di nuovo quando cambia, e ricontrolla due secondi dopo ogni notifica.
- Nove flag di stato dell'overlay — tra cui il flag del permesso di accessibilità, quelli di overlay visibile e modifica impostazioni, il preset selezionato, la posizione della freccia a fumetto, il flag di caricamento, il testo di ricerca e i titoli di menu dell'app di destinazione — venivano riscritti con valori invariati su percorsi frequenti (ogni cambio di app, ogni apertura dell'overlay, ogni aggiornamento della lista finestre, la configurazione delle finestre di ogni schermo), e ogni scrittura costringeva tutte le viste che leggevano il flag a rivalutarsi su ogni schermo. Ora pubblicano una modifica solo quando il valore cambia davvero.
- Leggere posizione e dimensione di una finestra — la lettura di Accessibilità più frequente di Tiley (ogni 16 ms durante il trascinamento di un gruppo collegato, a ogni correzione al rilascio, a ogni spostamento) — costava due round-trip; ora ne costa uno, e la risoluzione della destinazione legge posizione, dimensione e titolo insieme. Il rilascio di un trascinamento di gruppo riconvalidava inoltre tutti i gruppi invece di quello trascinato, rileggeva due volte i frame dei membri per l'aggiornamento dei badge e rileggeva i frame della coppia prima ancora di decidere se servisse una correzione; durante il ridimensionamento ogni follower veniva verificato con una lettura extra anche quando l'app aveva accettato la dimensione. Ora il passaggio al rilascio ricalcola solo il gruppo trascinato e riutilizza i frame già letti, e la verifica per tick viene eseguita solo quando l'app ha rifiutato la dimensione richiesta.
- L'avvio e il salvataggio delle impostazioni ora saltano il lavoro il cui risultato non poteva cambiare. All'avvio ogni impostazione salvata veniva riscritta in UserDefaults subito dopo la lettura (fino a nove scritture), i badge della barra di stato e del Dock venivano composti tre volte prima della comparsa della prima finestra, lo stato dell'elemento di login veniva interrogato due volte via XPC, l'updater di Sparkle veniva istanziato prima della prima finestra e l'elenco delle finestre veniva enumerato due volte, scartando il primo risultato. Alla chiusura del foglio delle impostazioni ogni impostazione veniva applicata incondizionatamente, con un round-trip di registrazione/annullamento `SMAppService` e, con l'icona del Dock nascosta, una transizione di policy che nascondeva tutte le finestre per un fotogramma anche senza alcuna modifica. Ora le impostazioni vengono applicate solo se differiscono, lo stato dell'elemento di login viene interrogato una volta, l'updater parte un giro di run loop dopo la comparsa della griglia e l'enumerazione iniziale viene eseguita una sola volta.
- Il collegamento di uno schermo, il risveglio dallo stop o un cambio di risoluzione attivano la notifica dei parametri dello schermo più volte di seguito e, con l'overlay aperto, ogni evento distruggeva e ricreava tutte le finestre dell'overlay; ogni controller di finestra ripeteva inoltre il proprio relayout in tre passaggi per ogni evento accumulato. La raffica viene ora unificata in un unico passaggio circa 150 ms dopo l'ultimo evento, il passaggio viene saltato del tutto se la geometria per schermo non è cambiata e ogni controller riavvia una singola sequenza di relayout invece di accodarne una per evento. Le finestre dell'overlay non forzano più un layout e un disegno sincroni quando il loro frame viene impostato subito prima della visualizzazione e, alla riapertura dell'overlay con la stessa configurazione di schermi, le finestre degli schermi secondari vengono mostrate al giro successivo così che la finestra dello schermo di destinazione compaia prima.
- I badge di collegamento del gruppo non creano e rilasciano più un pannello flottante e la sua hosting view SwiftUI a ogni cambiamento dell'insieme dei badge (che avviene a ogni spostamento del focus tra finestre raggruppate o candidate); i pannelli dissolti vengono conservati in un piccolo pool e riutilizzati, con lo stato di hover azzerato per il nuovo badge, e un badge viene portato in primo piano solo se non è già sullo schermo invece di tre o quattro volte per ciclo di hover. In modalità di modifica dei preset, il badge "assegna applicazione" sui rettangoli non assegnati ricostruiva l'immagine del simbolo a ogni aggiornamento del genitore; ora lo fa solo quando cambia la dimensione.
- Rilasciando un gruppo collegato spinto oltre il bordo dello schermo, le finestre saltavano violentemente. La correzione al rilascio cercava di restringere la finestra trascinata fuori dal territorio della compagna; quando l'app rifiutava (la sua larghezza minima), il setter completo del frame faceva rimbalzare la finestra fino all'angolo dello schermo e ritorno a ogni tentativo — nove volte in mezzo secondo — e poi la trascinava dentro l'area visibile dello schermo, a centinaia di punti da dove era stata lasciata. Ora la correzione inizia con un semplice spostamento/ridimensionamento, si ferma non appena l'app rifiuta, non ricolloca mai una finestra nell'area visibile e risolve la sovrapposizione spostando le finestre: la compagna viene spinta verso l'esterno oppure, se non può andarci, la finestra trascinata viene riportata indietro così che la coppia torni a toccarsi. Non viene più memorizzato in cache il frame di una correzione rifiutata, cosa che faceva comportare male il trascinamento successivo come un ridimensionamento.

### Rimosso

- Rimosso un messaggio di stato interno scritto a ogni azione di layout ma mai mostrato nell'interfaccia (un residuo di un'interfaccia precedente), insieme alle sue undici chiavi di localizzazione ormai inutilizzate in tutte le lingue. Nessun cambiamento visibile nel comportamento.

## [5.2.1] - 2026-07-31

### Corretto

- Corretto: le immagini di sfondo in cache ora vengono ridotte alla risoluzione di anteprima dell'overlay invece di restare alla piena risoluzione della foto del desktop. Questo riduce in modo significativo la memoria residente e il picco di memoria quando si apre Tiley con sfondi personalizzati di grandi dimensioni, senza cambiare il posizionamento dello sfondo né il rilevamento del colore della barra dei menu.

## [5.2.0] - 2026-07-31

### Corretto

- Corretto: l'icona dell'app di Tiley risultava troppo simile a quella del sistema operativo desktop più diffuso.
- Corretto: le immagini di sfondo memorizzate nella cache per display scollegati o riconfigurati potevano restare in memoria finché non cambiava la versione dell'immagine del desktop. Ora Tiley invalida subito la cache degli sfondi quando cambia la configurazione degli schermi, riducendo l'uso inutile di memoria dopo il collegamento, lo scollegamento o il riordino dei monitor.
- Corretto: dopo il download di un aggiornamento, la finestra di dialogo "Installa e riavvia" di Sparkle poteva finire dietro la finestra delle impostazioni. Il codice che ripristinava la finestra delle impostazioni veniva eseguito nel callback `didFinishUpdateCycleFor` di Sparkle, ma quel callback scatta quando termina il ciclo di verifica dell'appcast — subito dopo che l'utente preme "Installa aggiornamento" nella prima finestra di dialogo, ben prima che il download termini e che compaia la finestra di installazione/riavvio. La finestra delle impostazioni veniva quindi riportata davanti a quelle finestre ancora attive. Il ripristino ora attende `standardUserDriverWillFinishUpdateSession` ogni volta che Sparkle ha mostrato un'interfaccia all'utente; `didFinishUpdateCycleFor` ripristina la finestra delle impostazioni solo per controlli in background davvero silenziosi, senza alcuna finestra di dialogo di Sparkle.
- Corretto: applicare un layout subito dopo l'apertura di Tiley poteva selezionare le finestre nell'ordine precedente all'aggiornamento. L'elenco delle finestre nella barra laterale viene popolato prima dalla cache e sostituito solo quando arriva l'acquisizione autorevole in background, quindi una scorciatoia di preset o un clic sull'anteprima del layout premuto in quell'intervallo sceglieva gli obiettivi dall'ordine obsoleto. Ora l'applicazione del layout attende l'elenco aggiornato e viene eseguita su di esso; le finestre di Tiley vengono nascoste subito, così l'interazione resta reattiva.
- All'apertura di Tiley, le finestre in miniatura dell'anteprima del mini-desktop potevano essere disegnate brevemente in posizioni obsolete, per poi spostarsi in quelle corrette uno o due secondi dopo, al termine della cattura asincrona delle finestre. Il primo fotogramma viene disegnato dalla lista di finestre in cache, che contiene solo le coordinate registrate al momento della sua creazione: le finestre spostate o ridimensionate mentre l'interfaccia di Tiley era chiusa apparivano quindi nella vecchia posizione. Il riallineamento della cache eseguito prima della visualizzazione ora aggiorna anche le coordinate (e lo schermo di appartenenza) di ogni finestra dallo stesso rapido snapshot CGWindowList già usato per l'ordine Z, così le finestre in miniatura appaiono nelle posizioni attuali fin dal primo fotogramma.

## [5.1.9] - 2026-05-12

### Corretto

- Corretto un problema per cui un'icona Tiley appariva nel Dock all'avvio (senza il puntino dell'app in esecuzione) anche con "Mostra icona Dock" disattivato. La causa era una scena `Window` ancora di SwiftUI che, durante l'avvio, registrava brevemente una finestra di 0×32 pt presso macOS — abbastanza a lungo da aggiungere una voce al Dock prima che la nostra politica `.accessory` avesse effetto. La scena ancora è stata rimossa; la politica di attivazione è ora gestita interamente da `applicationWillFinishLaunching` e dalla logica esistente di `applyDockIconVisibility`.

## [5.1.8] - 2026-05-09

### Corretto

- Nelle finestre raggruppate con i bordi superiore e inferiore allineati, le altezze ora restano allineate anche quando si aumentano e non solo quando si riducono. Il setter di frame della finestra follower applicava prima la dimensione e poi la posizione; un ingrandimento che avrebbe spinto il bordo superiore oltre la barra dei menu o il bordo dello schermo veniva silenziosamente limitato dall'app — la base seguiva il trascinamento, ma il bordo superiore scivolava verso il basso. Il setter ora preposiziona il follower nella sua collocazione finale prevista prima di applicare la nuova dimensione; un fix finale di posizione basato sulla dimensione effettivamente accettata dall'app mantiene fissato il bordo di contatto anche quando entrano in gioco i vincoli min/max. Al rilascio del trascinamento, un passaggio di "snap" finale riallinea i bordi superiore/inferiore (o sinistro/destro) che la cache considerava allineati con la sorgente, eliminando gli scostamenti residui di pochi pixel.

## [5.1.7] - 2026-05-08

### Rimosso

- È stato rimosso il percorso di fallback che riempiva lo sfondo dei mini schermi nella griglia di layout con la cache BMP dell'agente degli sfondi, per i tipi di sfondo privi di una miniatura dedicata (libreria Foto, Aerial ecc.). La cache si trova nel container di `com.apple.wallpaper.agent` (`~/Library/Containers/com.apple.wallpaper.agent/Data/Library/Caches/`) e su macOS Sequoia accedervi attiva la nuova finestra di autorizzazione "Dati delle app", una richiesta sproporzionata per un'immagine di sfondo puramente estetica. Ora Tiley si basa solo sull'URL pubblico dello sfondo della scrivania e su `/System/Library/Desktop Pictures/.thumbnails/`; quando nessuna delle due fonti riesce a risolvere lo sfondo, l'immagine viene omessa e vengono disegnate solo la griglia, il colore di riempimento e la disposizione dello schermo.

## [5.1.6] - 2026-05-08

### Corretto

- Al primo avvio su un Mac nuovo non compare più una finestra di richiesta di autorizzazione spuria "Ricezione della pressione dei tasti" (Monitoraggio degli input). La finestra veniva mostrata perché Tiley creava un `CGEventTap` per il monitoraggio dei clic del mouse prima che l'Accessibilità fosse concessa; il tap viene ora creato in modo differito, nel momento esatto in cui l'Accessibilità passa allo stato concesso, così macOS considera la creazione del tap coperta dall'approvazione dell'Accessibilità e salta del tutto la richiesta di Monitoraggio degli input.
- Dopo aver concesso l'Accessibilità per la prima volta ed essere tornati a Tiley, l'elenco delle finestre nella barra laterale e la griglia di layout ora si popolano immediatamente invece di restare bloccati su "Nessuna finestra". In precedenza la cache dell'elenco delle finestre veniva riempita con un risultato vuoto mentre l'Accessibilità mancava e poi trattata come affidabile una volta ottenuto il permesso; ora l'aggiornamento della cache viene saltato senza Accessibilità e, nel percorso di ritorno dopo la concessione, la griglia di layout viene attivata esplicitamente e si avvia una nuova cattura.

## [5.1.5] - 2026-05-08

### Corretto

- Il badge di raggruppamento finestre (il cerchio fluttuante mostrato tra le finestre collegate) non si sovrappone più ai sheet e alle finestre di dialogo modali presentati dalla stessa applicazione. Il rilevamento copre i sottoruoli della finestra in primo piano `AXDialog` / `AXSystemDialog`, il ruolo `AXSheet` e le finestre padre con uno sheet associato; finché uno qualsiasi di questi è visibile il badge viene nascosto e riappare una volta chiuso il modale.

## [5.1.4] - 2026-05-03

### Corretto

- Dopo aver disgregato esplicitamente una coppia di finestre, averle allontanate e poi riavvicinate fino a far combaciare i bordi, il badge candidato "forma gruppo" riappare di nuovo. In precedenza la disgregazione interrompeva l'osservazione Accessibility sulle finestre ormai isolate, quindi i loro spostamenti manuali successivi non emettevano più gli eventi che alimentano la rilevazione di adiacenza — il badge smetteva silenziosamente di ricomparire finché qualcos'altro (un cambio di Space, l'attivazione di un'app, ecc.) non riattivava l'aggiornamento della cache dell'elenco finestre.

## [5.1.3] - 2026-04-27

### Corretto

- La finestra Impostazioni ora si apre al centro dell'intero schermo invece che al centro dell'area visibile esclusa del Dock, quindi appare nel vero centro dello schermo indipendentemente dalla posizione del Dock.

## [5.1.2] - 2026-04-26

### Corretto

- Tra finestre già collegate non compare più il badge candidato «Crea gruppo» — né tra coppie diventate adiacenti per caso dopo l'applicazione di una preimpostazione, né tra coppie appartenenti a due gruppi distinti, né tra coppie già connesse tramite il meccanismo di satellite delle preimpostazioni con app assegnate.
- I badge dei gruppi collegati ora vengono mostrati solo per il gruppo che contiene la finestra in primo piano (o connesso a essa tramite satelliti). I badge di gruppi di sfondo non correlati che condividevano semplicemente l'app della finestra focalizzata sono spariti.
- Portare in primo piano una finestra raggruppata — con un clic, selezionandola nella sidebar di Tiley e premendo Invio, o tramite il click-to-activate di macOS — porta ora avanti l'intero gruppo in modo affidabile. Sono stati corretti diversi casi in cui una finestra sorella del gruppo restava dietro un'altra finestra (finestre di un'altra app intercalate tra membri del gruppo, l'app rialzava la finestra principale precedente al posto di quella selezionata, e l'animazione di ripristino dei decentramenti fuori schermo di Tiley stesso veniva scambiata per un trascinamento manuale).

### Modificato

- Applicando una preimpostazione di layout la cui coppia raggruppata coinvolge una finestra già membro di un gruppo esistente, tutto non viene più unito in un unico gruppo più grande. La finestra condivisa diventa un'«ancora finestra» e ciascuno dei suoi partner (gli altri membri del gruppo preesistente e il partner appena aggiunto) viene registrato come satellite, rispecchiando il modello già usato per gli slot di preimpostazione assegnati alle app. Ogni coppia mantiene il proprio layout memorizzato: cliccando su un satellite l'ancora viene portata in primo piano e vengono ripristinate le posizioni salvate di quella coppia; cliccando sull'ancora, il satellite attualmente più in primo piano diventa la coppia attiva. Esempio: con un gruppo A↔B esistente, applicare una preimpostazione che accoppia C↔A lascia A↔B intatto — cliccando B, A torna accanto a B nel layout originale A↔B; cliccando C, A si posiziona accanto a C nel layout C↔A della preimpostazione. La coppia attiva mostra il badge di collegamento come prima; il passaggio tra satelliti ricostruisce dinamicamente il gruppo spaziale

## [5.1.1] - 2026-04-25

### Aggiunto

- Il menu di hover sul badge di collegamento di un gruppo di finestre ora include un terzo pulsante accanto a quello di scambio: **Uniforma l'altezza delle finestre** (per le coppie sinistra/destra, icona con frecce su/giù) oppure **Uniforma la larghezza delle finestre** (per le coppie alto/basso, icona con frecce sinistra/destra). Allinea i due lati del badge (tutti i membri del gruppo, ripartiti rispetto alla linea di contatto) sull'asse perpendicolare. "Entrambi i lati" non si riferisce solo alle due finestre direttamente collegate dal badge, ma a **tutti i membri del gruppo che stanno dallo stesso lato della linea di contatto** — comprese le finestre "sorelle" che non sono collegate direttamente tra loro ma condividono un bordo padre (esempio: in alto `[A]`, in basso `[B]` e `[C]` che toccano entrambe il bordo inferiore di A senza essere collegate tra loro → cliccando "Uniforma larghezza" sul badge A↔B si tratta `{B, C}` come un unico lato e B+C insieme assumono la stessa larghezza di A). Su ciascun lato le finestre vengono ordinate e ridisposte bordo a bordo: i bordi più esterni vengono ancorati all'inviluppo esterno e le finestre adiacenti si incontrano nel punto medio dei loro bordi originali, quindi i bordi condivisi già allineati restano fermi mentre un eventuale spazio vuoto o sovrapposizione viene chiuso ripartendolo equamente tra le due. Il pulsante è nascosto quando entrambi i lati sono già allineati e non c'è alcuno spazio o sovrapposizione interna da sistemare
- I badge candidati per "formare un gruppo" compaiono ora anche quando si sposta o si ridimensiona manualmente una finestra in modo che il suo bordo finisca a contatto con quello di un'altra — non solo dopo aver applicato un layout di Tiley. Il badge appare nel momento in cui si rilascia il mouse (resta nascosto durante il trascinamento/ridimensionamento), e cliccandolo la coppia viene collegata in un gruppo di finestre esattamente come fa il badge candidato dopo l'applicazione di un layout
- Cliccando su un badge candidato per "formare un gruppo", il menu di hover (Separa / Scambia / Uniforma altezza o larghezza) appare immediatamente nello stesso istante in cui il gruppo viene creato — non serve più allontanare il cursore dal badge e riportarlo sopra
- Il menu di hover (la pillola delle azioni) ora compare e scompare con una dissolvenza invece che apparire o sparire di colpo. Durante la dissolvenza in uscita il pannello del badge mantiene la dimensione estesa così la pillola non viene tagliata; passando di nuovo il cursore durante l'animazione la chiusura viene annullata
- Due nuovi pulsanti nel menu di hover del badge collegato: **Riempi la larghezza dello schermo** (icona `rectangle.portrait.arrowtriangle.2.outward`) e **Riempi l'altezza dello schermo** (icona `rectangle.arrowtriangle.2.outward`). Scalano proporzionalmente tutte le finestre del gruppo in modo che il rettangolo che le contiene combaci con la larghezza o l'altezza dell'area visibile dello schermo (Dock e barra dei menu esclusi), preservando la spaziatura relativa tra i membri. Ciascun pulsante viene nascosto quando il gruppo occupa già lo schermo su quell'asse
- Passando il puntatore sul badge di collegamento tra due finestre reali raggruppate, ora compare un piccolo menu di azioni sotto il badge (o sopra, se sotto uscirebbe dallo schermo): un pulsante **Separa** e un pulsante per scambiare le finestre — **Scambia finestre sinistra/destra** o **Scambia finestre alto/basso** in base alla disposizione della coppia. Il badge stesso non si trasforma più nel pulsante di separazione; serve soltanto come indicatore visivo del collegamento. Lo scambio rimuove anche tutti gli altri collegamenti che le due finestre hanno con eventuali terze finestre, lasciando un gruppo pulito composto solo dalla coppia scambiata

### Corretto

- Quando si applica un preset di layout a più rettangoli, se una finestra non può ridursi al rettangolo di destinazione a causa della dimensione minima imposta dall'app, ora la larghezza o l'altezza della finestra adiacente viene adattata automaticamente in modo che il bordo condiviso resti allineato (mantenendo lo spazio del preset). In precedenza si verificavano sovrapposizioni o spazi disallineati
- L'indicatore di raggruppamento nella barra laterale ora mostra anche i collegamenti satellite degli slot app che non fanno parte del gruppo spaziale attualmente attivo. Quando viene applicato un preset con rettangoli assegnati ad applicazioni e coppie raggruppate, la finestra sul lato non assegnato viene registrata come satellite del bundle ID dell'app assegnata. Se si riapplica il preset (o un altro preset con la stessa app di ancoraggio) usando una finestra diversa, la coppia precedente esce dal `WindowGroup` spaziale, ma il suo collegamento satellite (il portare in primo piano al clic) viene mantenuto. Finora questi collegamenti "in background ma ancora attivi" non erano visibili nella barra laterale; ora vengono mostrati accanto ai partner spaziali attivi come icone delle app partner, e ciascuno può essere scollegato singolarmente con la stessa interazione hover → clic. Questo vale anche quando una singola finestra è satellite di più app di ancoraggio, o quando lo stesso bundle di una finestra di ancoraggio ha più satelliti registrati

### Modificato

- Quando si applica un preset di layout che incolla una finestra contro un bordo dello schermo, ora vengono interrotte solo le adiacenze di gruppo sul lato della finestra ridimensionata che si trova a filo del bordo dello schermo — le adiacenze sugli altri lati vengono mantenute. Ad esempio, con una coppia orizzontale A↔B e una coppia verticale A↔C, applicare "Riempi larghezza schermo" su A interrompe il collegamento A↔B (poiché il bordo destro di A diventa il bordo destro dello schermo), mentre il collegamento A↔C resta intatto finché il bordo inferiore di A non raggiunge il bordo inferiore dello schermo. In precedenza qualsiasi ridimensionamento Tiley che coinvolgesse solo parte di un gruppo dissolveva l'intero gruppo, indipendentemente dai bordi interessati
- L'indicatore di raggruppamento nella barra laterale è stato ridisegnato: invece di un badge di collegamento fluttuante tra le righe, ora ogni riga di finestra raggruppata mostra a destra — subito prima del badge dell'indice — le icone delle app di tutte le finestre partner collegate, affiancate l'una all'altra. Passando il cursore su un'icona partner, la riga della finestra partner viene evidenziata nella barra laterale e contemporaneamente quell'icona (oltre all'icona corrispondente nella riga della partner) passa allo stato rosso `x`, in modo da rendere subito evidente quali due finestre sono coinvolte. Un clic nello stato `x` scollega solo quella connessione: così, quando una finestra è collegata a più altre, i collegamenti possono essere sciolti uno alla volta. Lo spazio del badge dell'indice è sempre riservato, in modo che le righe restino allineate anche quando non viene mostrato alcun indice

## [5.1.0] - 2026-04-25

### Aggiunto

- Nuovo preset di layout predefinito "Centro": una griglia 4×4 con la regione centrale 2×2 selezionata, associato alla scorciatoia `C`
- Nuova riga "+" in fondo all'elenco dei preset di layout. Facendo clic viene creato un preset chiamato "Nuovo preset di layout" e si entra immediatamente in modalità di modifica
- Ora è possibile definire il raggruppamento direttamente durante la modifica di un preset di layout: in corrispondenza di ogni bordo condiviso tra le regioni del preset compare un badge `link.badge.plus`; fai clic per contrassegnare la coppia come raggruppata (il badge passa allo stato collegato; al passaggio del mouse mostra l'icona di rimozione). Passando il mouse su un preset nella barra laterale, anche nell'anteprima vengono mostrati i badge collegati, così si capisce a colpo d'occhio quali regioni verranno raggruppate. Applicando il preset, le finestre corrispondenti risultano già raggruppate fin da subito, senza ulteriori clic
- I rettangoli di un preset di layout ora possono essere associati a un'applicazione specifica. Nell'editor dei preset, ogni rettangolo mostra un badge `macwindow.badge.plus` — fai clic per scegliere un'applicazione in esecuzione (oppure sfoglia il filesystem tramite "Altra applicazione…"). I rettangoli assegnati vengono visualizzati come una finestra in miniatura con l'icona dell'app al posto del numero di indice; passa con il mouse e fai clic sull'icona per rimuovere l'assegnazione. All'applicazione del preset, un rettangolo assegnato riceve sempre la finestra in primo piano dell'app associata (avviando l'app e attendendo fino a 30 s se necessario). Se l'app è in esecuzione ma non ha finestre, viene mostrata una notifica di sistema. Quando una coppia raggruppata ha esattamente un lato assegnato, la finestra che finisce nel lato non assegnato viene collegata come "satellite" alla finestra dell'app assegnata per l'intera sessione: fare clic su una delle due porta in primo piano anche l'altra

### Modificato

- `debugLog` ora usa `@autoclosure`, così quando il log di debug è disattivato non viene sostenuto alcun costo per l'interpolazione delle stringhe dei messaggi di log

### Corretto

- I badge di collegamento per il raggruppamento delle finestre non compaiono più sulle finestre completamente nascoste dietro un'altra finestra. Dopo aver applicato un layout a molte finestre, i badge vengono mostrati solo tra le finestre visibili (in primo piano); le finestre coperte vengono escluse dai candidati al raggruppamento finché non vengono portate in primo piano

### Rimosso

- Rimosso il preset temporaneo "Ultima selezione" che veniva aggiunto automaticamente dopo l'applicazione di un layout. I nuovi preset ora si creano esplicitamente tramite la riga "+"

## [5.0.1] - 2026-04-23

### Corretto

- Corretto lo sfarfallio delle finestre raggruppate al ritorno alla loro app tramite Cmd+Tab. Il collegamento Z-order poteva attivarsi prima che macOS avesse terminato di portare in primo piano le finestre dell'app, facendo apparire brevemente un membro del gruppo non focalizzato davanti a quello con il focus

## [5.0.0] - 2026-04-22

### Aggiunto

- Aggiunto il raggruppamento delle finestre. Dopo aver applicato un preset di layout con più finestre, appare un badge di collegamento (`link.badge.plus`) al centro di ogni bordo a contatto. Facendo clic sul badge le finestre vengono raggruppate: trascinare una finestra sposta insieme tutte le membri, ridimensionare il bordo condiviso ridimensiona la finestra adiacente in senso opposto e portare in primo piano una membro eleva le altre immediatamente sotto. Passando il mouse sul badge appare un'icona per dissolvere il gruppo; chiudere una finestra del gruppo lo dissolve anche automaticamente
- Badge di collegamento nella barra laterale: nella barra laterale della finestra principale ora viene mostrato un piccolo indicatore di collegamento tra righe consecutive di finestre raggruppate, in modo da vedere a colpo d'occhio quali finestre sono associate. Se una finestra raggruppata rischierebbe di essere separata dalla sua compagna da un blocco di intestazione dell'app, viene estratta da quel blocco e posizionata direttamente sotto la compagna per mantenere visibile il collegamento

### Corretto

- Corretto il problema per cui le anteprime al passaggio del mouse e durante il trascinamento sulla griglia della finestra principale usavano lo stile di rettangolo della modifica di un preset (riempimento colorato, senza barra del titolo) anche durante la normale applicazione di un layout; al di fuori della modifica di un preset viene ora mostrata correttamente la finestra in miniatura con icona dell'app, nome dell'app e titolo della finestra
- Corretto il problema per cui, applicando un layout affiancato a una selezione multipla, una delle due finestre finiva occasionalmente nella posizione sbagliata. L'animazione che sposta temporaneamente in basso le finestre che coprono quella selezionata continuava a girare anche dopo l'applicazione del layout, sovrascrivendo le posizioni finali
- Corretto il problema per cui, dopo aver applicato un layout affiancato, una finestra già posizionata poteva scivolare lentamente verso l'angolo in basso a destra. La pulizia differita eseguita dopo aver nascosto la finestra principale poteva avviare un'animazione di ripristino mentre la finestra appena collocata era ancora elencata fra le finestre spostate, trascinandola così verso la sua posizione precedente allo spostamento

## [4.4.3] - 2026-04-20

### Modificato

- Durante la modifica di un preset di layout, le anteprime al passaggio del mouse e durante il trascinamento sulla griglia usano ora lo stesso stile di rettangolo delle selezioni confermate: colorate con la tinta del prossimo indice e con il numero di indice da assegnare mostrato al centro, senza barra del titolo e senza pulsante di eliminazione. Inoltre, passando il mouse su una cella vuota viene mostrata un'anteprima di una cella anche quando sono già registrati altri layout
- Durante la modifica di un preset, sia il rettangolo al passaggio del mouse sia il rettangolo di trascinamento mostrano ora al centro il numero di indice che verrà assegnato al momento della conferma (con lo stesso aspetto del rettangolo confermato), inclusa l'anteprima di una singola cella al passaggio del mouse. Le anteprime dei preset di layout (passaggio del mouse su un preset nella barra laterale e la sovrapposizione di anteprima a schermo intero durante l'applicazione di preset a selezione multipla) continuano a mostrare i numeri di indice

### Corretto

- Corretto lo spostamento della finestra principale al centro dello schermo quando si aggiungeva o modificava una griglia in un preset di layout con "Mostra vicino all'icona al clic" attivato; la finestra ora rimane ancorata vicino all'icona della barra dei menu
- Corretto il problema per cui i rettangoli di selezione confermati venivano talvolta visualizzati senza riempimento e senza bordo (con solo il pulsante di chiusura e l'etichetta numerica visibili) quando un preset di layout conteneva più selezioni

## [4.4.2] - 2026-04-19

### Corretto

- Corretto l'ordine di sovrapposizione invertito quando si applica un layout a più finestre selezionate; la prima finestra selezionata (principale) ora passa in primo piano come previsto

## [4.4.1] - 2026-04-18

### Modificato

- All'apertura tramite scorciatoia, l'anteprima dello schermo in miniatura – e non l'intera finestra – è ora centrata sul display. Il riferimento è l'intero frame dello schermo (con barra dei menu e Dock), quindi la miniatura resta centrata anche quando il Dock è a sinistra o a destra
- Quando "Mostra vicino all'icona al clic" è attivo, facendo clic sull'icona della barra dei menu il centro dell'anteprima in miniatura (e non quello dell'intera finestra) viene allineato all'icona; il triangolo del fumetto punta ancora direttamente all'icona

## [4.4.0] - 2026-04-17

### Modificato

- Miglioramento delle anteprime delle finestre in miniatura sulla griglia: il passaggio del mouse e il trascinamento mostrano ora finestre in miniatura colorate invece di rettangoli a tinta unita, gli schermi secondari mostrano lo stesso stile di finestra in miniatura dello schermo principale e le celle della griglia rimangono visibili durante il trascinamento
- Semplificazione della sovrapposizione sugli schermi non di destinazione: rimossa l'icona di disposizione miniatura degli schermi, visualizzata solo una grande freccia direzionale centrata
- Le interazioni della griglia sulle finestre degli schermi secondari ora rispondono al primo clic senza richiedere un clic aggiuntivo per ottenere il focus

### Corretto

- Corretto il triangolo del fumetto che scompariva e la finestra che si spostava verso l'alto prima dell'animazione di dissolvenza quando si chiudeva Tiley cliccando sull'icona della barra dei menu. Il triangolo ora rimane visibile durante la dissolvenza, come quando si chiude cliccando su un'altra finestra
- Corretto il triangolo del fumetto che appariva erroneamente sulle finestre degli schermi secondari quando Tiley veniva aperto dall'icona della barra dei menu
- Corretto i pulsanti della barra degli strumenti disabilitati all'avvio quando l'elenco delle finestre era già disponibile prima della comparsa della vista della barra laterale

## [4.3.9] - 2026-04-14

### Aggiunto

- Aggiunto un puntatore triangolare in stile fumetto sul bordo della finestra principale rivolto verso l'icona della barra dei menu o del Dock quando "Mostra vicino all'icona al clic" è abilitato

### Corretto

- Risolto un problema per cui, aprendo Tiley subito dopo aver cambiato app e prima che la cache dell'elenco finestre in background fosse aggiornata, la barra laterale mostrava brevemente in cima l'app precedentemente in primo piano o talvolta selezionava una finestra diversa da quella in primo piano

## [4.3.8] - 2026-04-13

### Aggiunto

- Animazione fluida di dissolvenza in entrata/uscita durante la visualizzazione e l'occultamento della finestra overlay tramite Core Animation accelerata dalla GPU

### Corretto

- I pulsanti della barra degli strumenti erano disabilitati al primo avvio fino a quando non si modificava la selezione della finestra nella barra laterale

## [4.3.7] - 2026-04-10

### Modificato

- Miglioramento significativo della velocità di apertura della finestra overlay. Le operazioni pesanti (query Accessibility/CoreGraphics, costruzione dell'anteprima layout) vengono eseguite in modo differito dopo la visualizzazione della finestra, e la lista finestre pre-memorizzata viene mantenuta tra le sessioni

## [4.3.6] - 2026-04-10

### Aggiunto

- Aggiunta opzione per mostrare la finestra di Tiley vicino all'icona della barra dei menu o del Dock al clic (attiva per impostazione predefinita)

## [4.3.5] - 2026-04-09

### Corretto

- Corretta l'incoerenza del raggio degli angoli della finestra in miniatura sullo schermo mini durante le anteprime al passaggio del mouse e durante il trascinamento per corrispondere alla finestra selezionata

## [4.3.4] - 2026-04-09

### Corretto

- La finestra delle impostazioni viene chiusa prima del controllo aggiornamenti di Sparkle, impedendo che l'anteprima della griglia al passaggio del mouse la porti in primo piano e nasconda i dialoghi di Sparkle. La finestra delle impostazioni viene ripristinata al termine del ciclo di aggiornamento

## [4.3.3] - 2026-04-09

### Aggiunto

- Ora è possibile spostare la finestra trascinando la barra dei suggerimenti tastiera, le aree barra dei menu/Dock del mini schermo, le zone vuote della barra laterale e gli spazi tra i pulsanti della barra degli strumenti

### Corretto

- Il trascinamento nella parte superiore della griglia spostava la finestra anziché selezionare le celle

## [4.3.2] - 2026-04-08

### Corretto

- Corretto un bug per cui potevano essere selezionate due finestre quando si richiamava Tiley subito dopo aver cambiato finestra

## [4.3.1] - 2026-04-07

### Corretto

- La finestra delle impostazioni viene ora nascosta quando Sparkle mostra la finestra di aggiornamento, impedendo che l'anteprima della griglia al passaggio del mouse porti la finestra delle impostazioni in primo piano e blocchi il pulsante "Installa e riavvia"

## [4.3.0] - 2026-04-07

### Modificato

- La ricerca nella barra laterale ora utilizza la corrispondenza per sottosequenza — digitando "f1" si trova "Finder Users1" anche con caratteri non consecutivi
- La ricerca nella barra laterale include anche il nome originale (non localizzato) dell'app, quindi "ai" corrisponde a "Mail" anche quando l'app viene visualizzata con un nome localizzato

### Corretto

- Corretto un problema per cui la chiusura di una finestra causava talvolta la selezione multipla involontaria delle finestre successive nella barra laterale
- Corretto un problema per cui la finestra in miniatura sulla griglia non si aggiornava al nuovo obiettivo dopo la chiusura di una finestra

## [4.2.3] - 2026-04-05

### Aggiunto

- Il menu contestuale ora include "Chiudi N finestre" quando sono selezionate più finestre; le app con una sola finestra vengono terminate invece di chiudere solo la finestra, e la selezione viene ripristinata a una singola finestra dopo la chiusura

### Modificato

- Il passaggio del mouse su una cella della griglia ora mostra un'anteprima della finestra in miniatura con l'icona dell'app e la barra del titolo, al posto di un semplice rettangolo blu, uniformando l'aspetto con la selezione tramite trascinamento
- Dopo aver chiuso una finestra tramite il menu contestuale o il tasto "/", la barra laterale ora seleziona l'elemento sotto la finestra chiusa; se non c'è un elemento sotto, viene selezionato quello sopra

### Corretto

- Le finestre spostate (non target) ora tornano correttamente alla posizione originale dopo l'applicazione di un layout multi-finestra
- "Ultima selezione" ora viene visualizzata correttamente anche quando il suo layout principale corrisponde a un preset che ha layout secondari (ad esempio, la selezione manuale della metà superiore non viene più nascosta dal preset "Metà superiore" che include anche un layout secondario per la metà inferiore)
- L'anteprima della griglia non veniva visualizzata al passaggio del mouse sulla sezione Griglia nelle Impostazioni
- L'anteprima della griglia non si aggiornava in tempo reale quando si modificavano i valori di righe, colonne o spaziatura nelle Impostazioni
- Gli stati "Mostra Scrivania" e Mission Control vengono automaticamente chiusi quando si richiama Tiley tramite la scorciatoia globale o l'icona nella barra dei menu
- La finestra di sovrapposizione di Tiley non viene più visualizzata in Mission Control / Exposé

## [4.2.2] - 2026-04-04

### Modificato

- Le finestre di sovrapposizione vengono ora pre-renderizzate con opacità zero e mantenute sullo schermo, quindi la visualizzazione della griglia di layout richiede solo una modifica dell'alfa — riducendo significativamente la latenza percepita
- La finestra delle impostazioni ora si chiude automaticamente quando si fa clic su un'altra applicazione; Tiley rimane nascosto fino a quando non viene premuta nuovamente la scorciatoia globale

### Corretto

- Corretto il clic sull'icona del Dock che mostrava "Nessuna finestra" invece delle impostazioni quando la finestra delle impostazioni era aperta
- Corretto la finestra delle impostazioni che scompariva permanentemente quando si disattivava "Mostra icona del Dock"
- Corretto la scorciatoia globale che smetteva di funzionare dopo che la finestra delle impostazioni perdeva il focus a favore di un'altra applicazione

## [4.2.1] - 2026-04-04

### Modificato

- Aggiunto indicatore chevron al pulsante di ridimensionamento per rendere più chiaro che apre un menu a discesa
- Migliorato il timing dell'azione di ridimensionamento in modo che la finestra di Tiley scompaia prima del ridimensionamento della finestra di destinazione, rendendo l'interazione più intuitiva

## [4.2.0] - 2026-04-04

### Aggiunto

- Ridimensionamento delle finestre a dimensioni predefinite (16:9, 16:10, 4:3, 9:16) dal pulsante della barra degli strumenti o dal menu contestuale; le dimensioni che superano lo schermo corrente vengono escluse automaticamente
- Anteprima dal vivo al passaggio del mouse sugli elementi del menu di ridimensionamento: sovrapposizione a dimensione reale sullo schermo di destinazione e anteprima finestra in miniatura sulla griglia (stesso stile dell'anteprima dei layout predefiniti)
- Anteprima finestra in miniatura (con barra del titolo e icona dell'app) mostrata durante la selezione trascinando sulla griglia

## [4.1.2] - 2026-04-03

### Aggiunto

- Badge con indice dell'ordine di selezione visualizzati a destra degli elementi finestra nella barra laterale quando sono selezionate due o più finestre

### Modificato

- L'elenco delle finestre nella barra laterale viene ora pre-memorizzato in background tramite listener di eventi del workspace (attivazione, avvio e chiusura delle app), in modo da apparire istantaneamente all'apertura dell'overlay
- Migliorato il comportamento dell'evidenziazione per gli elementi della barra laterale raggruppati per applicazione. L'intestazione dell'app viene mostrata come selezionata solo quando tutte le sue finestre sono selezionate, e passando il mouse sull'intestazione vengono evidenziati sia l'intestazione che tutte le finestre figlie
- Migliorato il comportamento di uscita dallo schermo intero: ora imposta direttamente l'attributo AXFullScreen (con pressione del pulsante come fallback), attendendo fino a 2 secondi per il completamento dell'animazione

### Corretto

- Risolto il problema per cui l'overlay non si apriva quando l'applicazione in primo piano non ha finestre. Ora viene mostrato un messaggio "Nessuna finestra" e il trascinamento viene disabilitato
- Risolto il problema per cui il desktop del Finder veniva trattato come una finestra ridimensionabile. Quando il desktop è in primo piano, viene ora selezionata la finestra reale del Finder più in primo piano, oppure viene mostrato "Nessuna finestra" se non ne esistono
- Corretto il problema per cui l'overlay non si apriva quando l'applicazione in primo piano non aveva finestre (ad es. Finder senza finestre aperte, app solo barra dei menu); ora viene utilizzata la finestra visibile più in alto sullo schermo
- Corretta la posizione della finestra che non veniva applicata correttamente su display non principali per alcune app (es. Notion). Aggiunta verifica della posizione con logica di ritentativo dopo il ridimensionamento per gestire le app che ripristinano la posizione in modo asincrono

## [4.1.1] - 2026-03-31

### Modificato

- La scorciatoia predefinita per selezionare la finestra successiva è stata cambiata da Tab a Space; la finestra precedente da Shift+Tab a Shift+Space
- Le finestre spostate ora tornano sempre alla posizione originale con animazione alla chiusura dell'overlay

## [4.1.0] - 2026-03-31

### Aggiunto

- Cambio finestra con tasti modificatori tenuti premuti (stile Cmd+Tab): dopo aver aperto l'overlay, tieni premuti i tasti modificatori e premi ripetutamente il tasto di attivazione per scorrere le finestre; rilascia i tasti modificatori per portare la finestra selezionata in primo piano; premi le scorciatoie locali del layout mentre tieni premuti i tasti modificatori per applicare il layout corrispondente
- Sezione riconoscimenti per le licenze di terze parti nelle Impostazioni (Sparkle, TelemetryDeck)

### Modificato

- I pannelli Impostazioni e Autorizzazioni sono ora finestre separate a livello normale (non flottante), in modo che le finestre di aggiornamento di Sparkle e altre finestre di sistema possano essere visualizzate sopra
- La barra laterale è ora sempre visibile; il pulsante mostra/nascondi è stato rimosso
- Il pulsante delle impostazioni è stato spostato dalla barra inferiore all'estremità sinistra della barra delle azioni nella barra laterale
- L'anteprima mini schermo ora ha angoli arrotondati su tutti e quattro i lati indipendentemente dal tipo di display
- La barra del titolo della finestra in miniatura ora mostra il nome dell'applicazione insieme al titolo della finestra
- Il badge "Aggiornamento disponibile" è stato sostituito con un punto rosso sul pulsante delle impostazioni e un tooltip; nel pannello delle impostazioni viene mostrato un popover sul pulsante "Verifica aggiornamenti"

## [4.0.9] - 2026-03-30

### Corretto

- Il ridimensionamento della finestra falliva e la posizione veniva spostata per alcune applicazioni: la posizione di rimbalzo quando il ridimensionamento iniziale veniva rifiutato era in fondo allo schermo (nessuno spazio per espandersi), lasciando la finestra in una posizione errata. Ora il rimbalzo avviene nella parte superiore dell'area visibile e la posizione viene ripristinata esplicitamente se il ridimensionamento continua a fallire
- Le finestre spostate a volte non venivano ripristinate nella posizione originale dopo aver selezionato una finestra in background: il ripristino cercava le finestre in un elenco potenzialmente obsoleto, causando errori. I riferimenti alle finestre vengono ora memorizzati direttamente nei dati di tracciamento dello spostamento e la pulizia viene posticipata fino al completamento dell'animazione di ripristino
- I pulsanti "Aggiungi scorciatoia" / "Aggiungi scorciatoia globale" rispondevano solo ai clic vicino al centro: padding e sfondo sono stati spostati all'interno dell'etichetta del pulsante in modo che l'intera area visibile sia cliccabile

## [4.0.8] - 2026-03-30

### Corretto

- Il pannello delle autorizzazioni non viene più visualizzato sopra altre app e finestre di dialogo del sistema durante la richiesta di accesso all'accessibilità
- L'anteprima dello sfondo non veniva visualizzata su macOS Tahoe 26.4: adattamento al cambiamento di struttura del plist dello Store sfondi (`Desktop` → chiave `Linked`), gli sfondi Foto vengono caricati dalla cache BMP dell'agente sfondi, aggiunto il valore di posizionamento `FillScreen` (sostituto di `Stretch` su Tahoe), e abilitate le impostazioni della modalità di visualizzazione per i fornitori di sfondi non di sistema
- Le modalità di visualizzazione centrata e a mosaico renderizzavano le immagini troppo piccole quando i metadati DPI dell'immagine non erano 72 (ad es. screenshot Retina a 144 DPI); ora vengono sempre utilizzate le dimensioni reali in pixel

## [4.0.7] - 2026-03-29

### Corretto

- La modalità di visualizzazione a mosaico dello sfondo non veniva riflessa nell'anteprima del mini schermo (il valore di posizionamento "Tiled" dal plist dello Store sfondi di macOS non veniva abbinato correttamente)
- Aggiunta registrazione di debug per la pipeline di risoluzione dello sfondo per aiutare a diagnosticare problemi di visualizzazione

## [4.0.6] - 2026-03-29

### Aggiunto

- Passando il cursore su un preset multi-layout, vengono mostrati i numeri di indice del layout sulla griglia mini-schermo, sull'anteprima a dimensione reale e sulla lista finestre della barra laterale, rendendo immediatamente chiaro quale layout viene applicato a ciascuna finestra indipendentemente dalla percezione dei colori

### Modificato

- Interfaccia della finestra di impostazioni ottimizzata per adattarsi al look & feel di macOS Tahoe: pulsanti della barra degli strumenti e della barra delle azioni unificati con forma a capsula e sfondi hover/pressione adattivi al sistema, schede sezione impostazioni con sfondo grigio chiaro senza bordo, toggle ridimensionati alla dimensione di Preferenze di Sistema, e lista scorciatoie ristrutturata con una sezione indipendente "Scorciatoie spostamento display"

### Corretto

- Le finestre della barra laterale che superano il numero di layout del preset ora mostrano correttamente il colore dell'ultimo layout invece del colore di selezione principale

## [4.0.5] - 2026-03-29

### Corretto

- Le finestre spostate per mostrare la finestra di destinazione selezionata ora vengono ripristinate correttamente alla posizione originale anche durante la navigazione rapida
- L'anteprima del ridimensionamento di una singola finestra era troppo tenue rispetto alle anteprime del layout multi-finestra; ora utilizza la stessa opacità

## [4.0.4] - 2026-03-29

### Aggiunto

- Al passaggio del mouse su un preset, l'anteprima del mini-schermo mostra le barre del titolo delle finestre (icona app, nome app, titolo finestra)

### Modificato

- La barra del titolo dell'anteprima layout a dimensione reale ora mostra il nome dell'app insieme al titolo della finestra (formato: "Nome App — Titolo Finestra")

## [4.0.3] - 2026-03-29

### Aggiunto

- I preset con layout multipli ora ridimensionano più finestre anche con una sola finestra selezionata, utilizzando l'ordine Z effettivo (la finestra più in primo piano per prima)
- Quando le finestre selezionate sono meno delle definizioni di layout, la finestra selezionata viene sempre trattata come principale e gli slot rimanenti vengono riempiti per ordine Z
- Al passaggio del mouse su un preset con layout multipli, le righe delle finestre interessate nella barra laterale vengono evidenziate con i colori del layout (blu, verde, arancione, viola)

## [4.0.2] - 2026-03-29

### Modificato

- L'anteprima del layout a dimensioni reali ora mostra solo le anteprime per il numero di selezioni definite nel preset (le finestre selezionate in eccesso rispetto al numero di selezioni del preset non vengono più visualizzate)

## [4.0.1] - 2026-03-29

### Modificato

- La palette dei colori di selezione ora cicla tra blu, verde, arancione e viola (4 colori), in modo che la 5ª selezione corrisponda alla 1ª
- I preset predefiniti (Metà sinistra/destra/superiore/inferiore) ora includono la metà opposta come selezione secondaria

## [4.0.0] - 2026-03-29

### Aggiunto

- Preset di layout a selezione multipla: definisci più aree della griglia per preset per posizionare finestre diverse in posizioni diverse
  - Ogni trascinamento nell'editor dei preset aggiunge una nuova selezione (1ª, 2ª, 3ª, ...)
  - Ogni selezione mostra il suo numero di indice e un pulsante di eliminazione
  - La sovrapposizione delle selezioni viene impedita (con feedback visivo)
  - Quando si applica un preset a selezione multipla, le finestre vengono assegnate per ordine di selezione: la prima finestra selezionata ottiene la selezione 1, la successiva la selezione 2, ecc.
  - Le miniature e le anteprime a dimensione reale mostrano tutte le selezioni con colori indicizzati
  - Le selezioni della griglia hanno un margine di 1pt dai bordi dello schermo per una migliore visibilità

### Modificato

- L'ordine delle finestre multiple ora segue l'ordine di selezione anziché l'ordine Z della barra laterale
  - La prima finestra selezionata è sempre la principale; le finestre aggiunte con Cmd+clic vengono aggiunte in ordine
  - La selezione per intervallo con Shift+clic mantiene la finestra di ancoraggio come principale
  - Influisce sull'applicazione dei preset, sul portare in primo piano (Invio) e sulla visualizzazione dell'anteprima

## [3.4.0] - 2026-03-28

### Aggiunto

- Selezione multipla delle finestre nella barra laterale con azioni in blocco
    - Clic sull'intestazione dell'app per selezionare tutte le sue finestre
    - Cmd+clic per aggiungere/rimuovere finestre singole
    - Shift+clic per selezionare un intervallo continuo di finestre
- Azioni in blocco per la selezione multipla: porta in primo piano (mantenendo l'ordine Z della barra laterale), ridimensiona/sposta nella griglia, sposta su un altro display, chiudi/esci
- Quando si chiudono più finestre selezionate, le app con tutte le finestre selezionate vengono chiuse (eccetto il Finder)

### Modificato

- Cliccando sull'intestazione di un'app nella barra laterale ora si selezionano tutte le finestre di quell'app (in precedenza veniva selezionata solo la finestra in primo piano)
- Selezionando una finestra all'interno di un gruppo di app, l'intestazione dell'applicazione rimane evidenziata
- Per le app non-Finder con più finestre, nella barra delle azioni viene mostrato un pulsante "Esci dall'app" accanto a "Chiudi finestra"
- Il tooltip "Chiudi finestra" ora mostra il nome della finestra (es.: Chiudi "Documento")

## [3.3.2] - 2026-03-28

### Aggiunto

- I tasti di scelta rapida per "Seleziona finestra successiva", "Seleziona finestra precedente", "Porta in primo piano" e "Chiudi/Esci" sono ora configurabili nella sezione scorciatoie delle preferenze
- Nuova voce di menu contestuale "Chiudi le altre finestre di [App]" facendo clic destro su una finestra nella barra laterale (visibile solo quando l'app ha più finestre)

### Modificato

- La sezione di configurazione delle scorciatoie è stata riorganizzata in due gruppi: scorciatoie per le azioni sulle finestre e scorciatoie per lo spostamento del display
- Le scorciatoie per lo spostamento del display sono ora solo globali; il supporto per le scorciatoie locali e le relative opzioni di configurazione sono stati rimossi
- Su macOS 26 (Tahoe), i pulsanti della barra degli strumenti, il pulsante Esci, i pulsanti della barra delle azioni e il pulsante del menu a discesa utilizzano ora l'effetto Liquid Glass interattivo, in conformità con le Human Interface Guidelines
- Il colore di sfondo della finestra ora usa il colore di sistema per una migliore compatibilità con le modifiche all'aspetto di macOS
- Le finestre spostate tornano ora alla posizione originale con un'animazione quando si conferma una selezione, si applica un layout o si annulla con Escape

## [3.3.1] - 2026-03-28

### Aggiunto

- Quando si seleziona una finestra nella barra laterale, le finestre sovrapposte vengono spostate verso il basso con un'animazione fluida per rendere visibile la finestra selezionata senza cambiare il focus
- Viene mostrato un bordo evidenziato attorno alla finestra attualmente selezionata nella barra laterale

### Corretto

- Corretto l'ordine di navigazione Tab/frecce per corrispondere all'ordine di visualizzazione della barra laterale (raggruppato per spazio, schermo e applicazione)
- Le finestre spostate vengono ripristinate alla loro posizione originale quando la selezione viene annullata (Esc) o Tiley viene chiuso

## [3.3.0] - 2026-03-27

### Corretto

- Correzione preventiva dell'utilizzo eccessivo della CPU che poteva verificarsi in ambienti multi-display
- Correzione di un ciclo di ridisegno dell'icona della barra di stato che poteva causare un utilizzo della CPU al 100% quando veniva visualizzato un badge sovrapposto (notifica di aggiornamento o indicatore di debug)
- Le finestre di Tiley ora fluttuano sempre sopra le finestre normali per non essere nascoste durante il cambio con Tab

## [3.2.9] - 2026-03-27

### Corretto

- Corretto l'ordine di navigazione Tab/frecce per corrispondere all'ordine di visualizzazione della barra laterale (raggruppato per spazio, schermo e applicazione)

## [3.2.8] - 2026-03-26

### Corretto

- Corretto il problema nella barra laterale in cui Tab/frecce alternavano solo tra due finestre invece di scorrere tutte le finestre

## [3.2.7] - 2026-03-26

### Corretto

- Corretto un arresto anomalo che si verificava all'avvio come elemento di login (correzione incompleta nella versione 3.2.6)

## [3.2.6] - 2026-03-26

### Corretto

- Corretto un arresto anomalo che si verificava all'avvio come elemento di login

## [3.2.5] - 2026-03-26

### Modificato

- Sezioni scorciatoie e scorciatoie globali unificate in un'unica sezione
- Interfaccia di impostazione delle scorciatoie unificata per tutti i tipi

### Corretto

- Risolto un problema per cui la finestra principale poteva rimanere visibile quando l'app passava in background
- Corretto il bordo di evidenziazione tagliato dagli angoli arrotondati e dal notch sui display integrati (ora viene disegnato sotto l'area della barra dei menu)

## [3.2.4] - 2026-03-26

### Aggiunto

- Aggiunte scorciatoie per spostare le finestre tra gli schermi (principale, successivo, precedente, scegli dal menu, schermo specifico)

## [3.2.3] - 2026-03-25

### Aggiunto

- Aggiunti indicatori freccia direzionali al pulsante e alle voci di menu "Sposta su display", che mostrano visivamente la direzione del display di destinazione in base alla disposizione fisica degli schermi
- Quando la finestra selezionata si trova su un altro display, l'overlay a griglia mostra ora una freccia direzionale e un'icona della disposizione degli schermi al centro, guidando l'utente verso la posizione della finestra

### Modificato

- Regolato l'aspetto quando è disponibile un aggiornamento

## [3.2.2] - 2026-03-25

### Aggiunto

- La selezione di una finestra nella barra laterale la porta temporaneamente in primo piano per facilitarne l'identificazione; l'ordine originale viene ripristinato quando si passa a un'altra finestra o si annulla
- L'anteprima di ridimensionamento ora mostra una barra del titolo con l'icona dell'applicazione e il titolo della finestra, rendendo più intuitivo identificare quale finestra si sta disponendo

## [3.2.1] - 2026-03-25

### Corretto

- Corretta la barra laterale che non mostrava finestre in ambienti multi-schermo perché il filtro degli spazi considerava solo lo spazio attivo di un singolo display

## [3.2.0] - 2026-03-25

### Aggiunto

- Quando sono presenti più spazi Mission Control, la barra laterale mostra solo le finestre dello spazio attuale
- L'overlay a griglia ora mostra un'anteprima della finestra in miniatura con pulsanti semaforo, icona dell'app e titolo della finestra nella posizione attuale della finestra di destinazione

### Modificato

- La scomparsa dell'overlay è ora più reattiva durante l'applicazione dei layout o il passaggio in primo piano delle finestre
- Le finestre in modalità schermo intero nativa di macOS vengono ora automaticamente riportate alla modalità normale prima del ridimensionamento

## [3.1.1] - 2026-03-24

### Corretto

- Corretta la visualizzazione a mosaico anziché a riempimento delle miniature degli sfondi di sistema
- Corretta l'immagine errata per gli sfondi dinamici; aggiunto supporto miniature per gli sfondi basati su provider Sequoia, Sonoma, Ventura, Monterey e Macintosh
- Il testo della barra dei menu nell'anteprima della griglia si adatta ora alla luminosità dello sfondo (nero su sfondi chiari, bianco su scuri, come in macOS)

## [3.1.0] - 2026-03-24

### Modificato

- Sostituiti i menu kebab (…) al passaggio del mouse nella lista finestre con menu contestuali nativi macOS (clic destro)
- Aggiunti pulsanti di azione (Sposta sullo schermo, Chiudi/Esci, Nascondi altre app) accanto al campo di ricerca della barra laterale
- Le miniature della griglia delle preimpostazioni di layout ora riflettono le proporzioni dell'area utilizzabile dello schermo (escludendo barra dei menu e Dock), adattandosi all'orientamento verticale o orizzontale.

### Corretto

- Corretto un problema per cui il ridimensionamento delle finestre talvolta falliva quando si spostava una finestra su un altro schermo (in particolare su un monitor verticale più alto), introducendo un meccanismo di nuovo tentativo per gli spostamenti tra schermi

### Rimosso

- Rimossi i pulsanti del menu kebab e di chiusura al passaggio del mouse dalle righe della barra laterale (sostituiti da menu contestuali e barra delle azioni)

## [3.0.1] - 2026-03-23

### Aggiunto

- Quando si porta una finestra in primo piano tramite Invio o doppio clic, la finestra viene spostata sullo schermo in cui si trova il puntatore del mouse, se diverso. La finestra viene riposizionata per adattarsi allo schermo e ridimensionata solo se necessario.

### Modificato

- Prestazioni di visualizzazione dell'overlay migliorate di circa l'80% grazie al pooling/riutilizzo dei controller, al caricamento differito della lista delle finestre e al rendering prioritario dello schermo di destinazione
- Rinominata l'impostazione interna del log di debug da `useAppleScriptResize` a `enableDebugLog` per riflettere meglio il suo scopo

### Corretto

- Corretto il ridimensionamento della finestra che falliva silenziosamente sullo schermo principale per alcune app (es. Chrome). Il meccanismo di rimbalzo utilizzato per gli schermi secondari viene ora applicato anche allo schermo principale
- Corretto: il clic sull'icona della barra dei menu con l'overlay visibile ora chiude l'overlay (come ESC) invece di aprire la finestra principale

## [3.0.0] - 2026-03-23

### Aggiunto

- Integrazione dell'SDK TelemetryDeck per statistiche d'uso rispettose della privacy (apertura overlay, applicazione layout, applicazione preset, modifica impostazioni)
- Le finestre nella barra laterale sono raggruppate per schermo e per applicazione; le app con più finestre mostrano un'intestazione con le righe rientrate
- Le intestazioni dello schermo nella barra laterale hanno un menu con le azioni "Raccogli finestre" e "Sposta finestre su" per gestire le finestre tra schermi
- Menu dell'intestazione app con "Sposta tutte le finestre su un altro schermo", "Nascondi altre" e "Esci"
- Menu delle app a finestra singola con "Sposta su un altro schermo", "Nascondi altre" e "Esci"
- Gli schermi vuoti (senza finestre) sono mostrati nella barra laterale con la loro intestazione

### Modificato

- Lo sfondo della griglia ora riflette accuratamente le impostazioni di visualizzazione dello sfondo macOS (riempimento, adattamento, allungamento, centro e mosaico), inclusa la corretta scalatura delle tessere, il rapporto pixel fisico per la modalità centrata e il colore di riempimento per le aree letterbox
- L'anteprima della griglia di layout ora mostra la barra dei menu, il Dock e il notch, offrendo una rappresentazione più fedele dello schermo reale

### Corretto

- Corretto un problema in cui la finestra si spostava in una posizione inattesa dopo il ridimensionamento quando era già nella posizione di destinazione. Aggiramento della deduplicazione AX tramite pre-spostamento
- Ridotto lo sfarfallio durante il ridimensionamento su schermi non principali. Il ridimensionamento viene prima tentato sul posto; il rimbalzo allo schermo principale avviene solo in caso di fallimento completo
- Durante il rimbalzo allo schermo principale, la finestra viene ora posizionata sul bordo inferiore (quasi fuori schermo) anziché nell'angolo superiore sinistro, minimizzando lo sfarfallio

## [2.2.0] - 2026-03-21

### Modificato

- Le celle della griglia non selezionate sono ora trasparenti
- Le proporzioni della griglia corrispondono ora all'area visibile dello schermo (escluse barra dei menu e Dock); se la griglia risultasse troppo alta, la larghezza viene ridotta proporzionalmente per garantire la visibilità di almeno 4 preset
- Lo sfondo della griglia di layout mostra ora l'immagine del desktop (semitrasparente, angoli arrotondati)
- Le celle selezionate con trascinamento sono ora semitrasparenti, mostrando l'immagine del desktop sottostante
- L'evidenziazione al passaggio del cursore sui preset nella griglia usa ora lo stesso stile della selezione con trascinamento

### Aggiunto

- La barra laterale dell'elenco finestre viene ora visualizzata su tutti gli schermi nelle configurazioni multi-monitor, non solo sullo schermo di destinazione
- Lo stato della barra laterale (visibilità, elemento selezionato, testo di ricerca) viene sincronizzato tra tutte le finestre degli schermi
- Log di debug del ridimensionamento opzionale (`~/tiley.log`) (Impostazioni > Debug)

### Corretto

- Corretto un problema in cui il posizionamento della finestra utilizzava la geometria dello schermo obsoleta quando il Dock o la barra dei menu si mostravano/nascondevano automaticamente mentre l'overlay era aperto
- Corretto il ridimensionamento delle finestre che falliva sugli schermi non primari nelle configurazioni DPI miste; la finestra viene temporaneamente spostata sullo schermo primario per il ridimensionamento e poi posizionata nella posizione target
- Corretta la posizione non applicata dopo il ridimensionamento quando alcune app annullano silenziosamente le modifiche alla posizione (soluzione alternativa alla deduplicazione AX)
- Quando la dimensione minima della finestra di un'app impedisce la dimensione richiesta, la posizione viene ricalcolata affinché la finestra rimanga nell'area visibile dello schermo
- Eliminato lo sfarfallio visibile delle finestre quando si cambia la finestra di destinazione tra schermi; le finestre non vengono più ricreate al cambio di schermo

## [2.1.0] - 2026-03-20

### Aggiunto

- Doppio clic su una finestra nella barra laterale per portarla in primo piano e chiudere la griglia di layout
- Menu contestuale (pulsante puntini di sospensione) sulle righe delle finestre nella barra laterale con tre azioni:
  - "Chiudi altre finestre di [App]" — chiude le altre finestre della stessa app (mostrato solo quando l'app ha più finestre)
  - "Esci da [App]" — termina l'applicazione
  - "Nascondi finestre tranne [App]" — nasconde tutte le altre applicazioni (equivalente di Cmd-H), mostra l'app selezionata se era nascosta
- Le applicazioni nascoste (Cmd-H) appaiono ora nella barra laterale come voci segnaposto (solo nome dell'app) e vengono visualizzate al 50% di opacità
- Selezionando un'app nascosta (Invio, doppio clic, ridimensionamento griglia/layout) viene automaticamente mostrata e si opera sulla sua finestra in primo piano

## [2.0.3] - 2026-03-19

### Aggiunto

- Promemoria di aggiornamento discreti di Sparkle: quando un controllo in background trova una nuova versione, appare un punto rosso sull'icona della barra dei menu e etichette "Aggiornamento disponibile" accanto al pulsante ingranaggio e al pulsante "Verifica aggiornamenti" nelle impostazioni
- Se l'icona della barra dei menu è nascosta, viene mostrata temporaneamente con il badge al rilevamento di un aggiornamento e nascosta nuovamente al termine della sessione

### Modificato

- La finestra delle impostazioni viene ora nascosta quando Sparkle trova un aggiornamento (in precedenza solo all'inizio del download) e ripristinata in caso di annullamento
- Il titolo della finestra delle impostazioni è ora localizzato in tutte le lingue supportate
- Il numero di versione è stato spostato dal titolo delle impostazioni alla sezione Aggiornamenti, accanto al pulsante "Verifica aggiornamenti"

## [2.0.2] - 2026-03-19

### Aggiunto

- Pulsante di chiusura nelle righe della barra laterale delle finestre: passando il mouse sul nome di una finestra appare un pulsante × per chiuderla
- Impostazione "Esci dall'app alla chiusura dell'ultima finestra" (Impostazioni > Finestre): quando attiva (predefinito), chiudere l'ultima finestra di un'app chiude l'app; quando disattivata, viene chiusa solo la finestra
- Il tooltip del pulsante di chiusura mostra il nome della finestra; quando l'azione chiuderà l'app, mostra il nome dell'app
- Scorciatoia da tastiera "/" per chiudere la finestra selezionata (o uscire dall'app se è l'ultima finestra e l'impostazione è attiva)

## [2.0.1] - 2026-03-19

### Modificato

- Pannello impostazioni ridisegnato in stile Tahoe: sezioni con sfondo in vetro (Liquid Glass su macOS 26+), barra degli strumenti compatta con pulsanti indietro/esci e righe raggruppate in stile iOS con controlli in linea

## [2.0.0] - 2026-03-19

### Modificato

- Il menu a tendina per la selezione della finestra di destinazione è stato sostituito con un pannello laterale con Liquid Glass (macOS Tahoe); include un campo di ricerca con supporto completo IME, navigazione con tasti freccia e Tab/Maiusc+Tab, e Cmd+F per attivare/disattivare la visibilità

### Migliorato

- Le finestre nel pannello laterale sono elencate in ordine Z (dal fronte al retro) anziché raggruppate per applicazione
- Le finestre non standard (palette, barre degli strumenti, ecc.) sono state filtrate dall'elenco delle finestre di destinazione in modo da mostrare solo le finestre documento ridimensionabili

## [1.2.7] - 2026-03-18

### Migliorato

- La finestra principale viene chiusa automaticamente quando Sparkle inizia a scaricare un aggiornamento

### Corretto

- Eliminate le giunture visibili nell'anteprima dei vincoli di ridimensionamento quando le regioni di overflow (rosso) o underflow (giallo) vengono visualizzate contemporaneamente in entrambe le direzioni

## [1.2.6] - 2026-03-18

### Corretto

- Quando si ridimensiona una finestra in background della stessa applicazione tramite il ciclo Tab, la finestra viene ora portata in primo piano se risulterebbe nascosta dietro altre finestre di quella applicazione

## [1.2.5] - 2026-03-18

### Aggiunto

- Rilevamento dei vincoli di ridimensionamento delle finestre: rileva automaticamente la ridimensionabilità per asse tramite un controllo rapido a 3 livelli (non ridimensionabile → pulsante schermo intero → sonda da 1px come fallback)
- L'anteprima del layout ora mostra aree rosse dove la finestra non può espandersi e aree gialle dove non può ridursi, fornendo un feedback visivo sui vincoli di dimensione prima dell'applicazione

## [1.2.4] - 2026-03-17

### Migliorato

- Interfaccia di modifica dei preset di layout perfezionata: pulsante di eliminazione spostato accanto al pulsante di conferma, pulsanti di modifica/azione posizionati in una colonna dedicata per evitare sovrapposizioni con le scorciatoie
- La selezione della griglia è ora modificabile in modalità di modifica: trascina sulla griglia per aggiornare la posizione del preset con anteprima in tempo reale ed evidenziazione

## [1.2.3] - 2026-03-17

### Migliorato

- Perfezionamento dell'interfaccia di modifica dei preset di layout: il pulsante di eliminazione viene mostrato come overlay sull'anteprima della griglia, con dialogo di conferma, sfondo opaco al passaggio del mouse e stile dei pulsanti uniforme

## [1.2.2] - 2026-03-17

### Modificato

- Riprogettata la modifica dei preset di layout per un'esperienza di impostazione più intuitiva

## [1.2.1] - 2026-03-17

### Correzioni

- Corretto il dialogo "Sposta in Applicazioni" mostrato erroneamente invece di "Copia" durante l'avvio da un DMG scaricato (Gatekeeper App Translocation impediva il riconoscimento del percorso dell'immagine disco)

## [1.2.0] - 2026-03-17

### Aggiunto

- Cambio finestra di destinazione: premi Tab / Maiusc+Tab mentre la griglia è visualizzata per scorrere le finestre disponibili
- Menu a discesa finestra di destinazione: fai clic sull'area informazioni per selezionare una finestra da un menu a comparsa
- Tab e Maiusc+Tab sono ora tasti riservati e non possono essere assegnati come scorciatoie di layout

## [1.1.8] - 2026-03-16

### Aggiunto

- Dopo la copia da un DMG, viene offerta l'opzione di espellere l'immagine disco e spostare il file DMG nel Cestino
- Rilevamento di un DMG Tiley montato all'avvio da /Applicazioni (ad es. dopo copia manuale dal Finder) con offerta di espulsione e spostamento nel Cestino

## [1.1.7] - 2026-03-16

### Modificato

- Formato di distribuzione cambiato da zip a DMG con collegamento ad Applicazioni e layout Finder personalizzato (icone grandi, finestra quadrata)

### Correzioni

- Corretto "Sposta in Applicazioni" che falliva con errore di volume in sola lettura quando l'app veniva avviata da uno zip scaricato senza prima spostarla (Gatekeeper App Translocation)
- Mostra il dialogo "Copia in Applicazioni" invece di "Sposta" quando l'app viene avviata da un'immagine disco (DMG)

## [1.1.6] - 2026-03-16

### Correzioni

- Corretto il problema per cui la finestra delle impostazioni richiedeva due attivazioni per aprirsi su configurazioni multi-schermo (icona barra dei menu, Cmd+, e menu Tiley → Impostazioni tutti interessati)

## [1.1.5] - 2026-03-16

### Aggiunto

- Sovrapposizione multi-schermo: la finestra della griglia di layout appare ora simultaneamente su tutti gli schermi collegati
- Piastrellatura tra schermi: trascina la griglia o fai clic su un preset su uno schermo secondario per piastrellare la finestra di destinazione su quello schermo
- La sovrapposizione di anteprima appare sullo schermo dove viene visualizzata la finestra del preset

### Correzioni

- Corretto il layout massimizzato che non riempiva l'intero schermo durante la piastrellatura tra display di dimensioni diverse
- Corretto il problema per cui le scorciatoie da tastiera locali (tasti freccia, tasti di accesso rapido preset) non funzionavano dopo la seconda attivazione della sovrapposizione
- Corretto il problema per cui solo alcune finestre di sovrapposizione si chiudevano cliccando su una finestra di app in background; ora tutte le finestre si chiudono insieme
- Corretto l'evidenziazione hover/selezione preset che appariva su tutti gli schermi; ora appare solo sullo schermo dove si trova il cursore del mouse

## [1.1.4] - 2026-03-15

### Correzioni

- Corretto l'interruttore "Mostra icona Dock" che non funzionava: l'icona del Dock non appariva quando attivato, e la disattivazione faceva scomparire la finestra
- Impedito che l'app si chiudesse inaspettatamente alla chiusura di tutte le finestre
- Corretto il target della finestra che era Tiley stesso all'avvio tramite doppio clic; ora punta correttamente alla finestra dell'app precedentemente attiva
- Corretto il problema della finestra principale che appariva all'avvio come elemento di login: la finestra non si apre più all'avvio automatico del sistema

## [1.1.3] - 2026-03-15

### Correzioni

- Corretto il problema della sovrapposizione di anteprima della griglia che a volte rimaneva visibile sullo schermo, causando sovrapposizioni duplicate impilate

## [1.1.2] - 2026-03-15

### Aggiunto

- Localizzazione: spagnolo, tedesco, francese, portoghese (Brasile), russo, italiano

## [1.1.1] - 2026-03-15

## [1.1.0] - 2026-03-15

### Aggiunto

- Supporto modalità scura: tutti gli elementi dell'interfaccia si adattano automaticamente all'impostazione di aspetto del sistema

### Modificato

- La visualizzazione delle scorciatoie ora usa simboli (⌃ ⌥ ⇧ ⌘ ← → ↑ ↓) al posto dei nomi dei tasti in inglese

### Correzioni

- La finestra principale si nasconde automaticamente quando Sparkle mostra il dialogo di aggiornamento

## [1.0.1] - 2026-03-15

### Correzioni

- Aggiunta la localizzazione mancante per i tooltip dei pulsanti di aggiunta scorciatoia ("Aggiungi scorciatoia" / "Aggiungi scorciatoia globale")

## [1.0.0] - 2026-03-14

### Aggiunto

- Richiesta di spostare l'app in /Applicazioni quando avviata da un'altra posizione
- Flag globale per scorciatoia: ogni scorciatoia all'interno di un preset di layout può ora essere impostata individualmente come globale o locale
- Pulsanti di aggiunta separati per scorciatoie regolari e globali, con tooltip a comparsa istantanei

### Modificato

- Impostazione scorciatoia globale spostata dal livello preset al livello scorciatoia
- I preset esistenti con il vecchio flag globale a livello preset vengono migrati automaticamente

## [0.9.0] - 2026-03-14

- Rilascio iniziale

### Aggiunto

- Sovrapposizione a griglia per la piastrellatura delle finestre con dimensione griglia personalizzabile
- Scorciatoia da tastiera globale (Maiusc + Comando + Spazio) per attivare la sovrapposizione
- Trascinare sulle celle della griglia per definire l'area della finestra di destinazione
- Preset di layout per salvare e ripristinare le disposizioni delle finestre
- Supporto multi-display
- Opzione di avvio al login
- Localizzazione: inglese, giapponese, coreano, cinese semplificato, cinese tradizionale
