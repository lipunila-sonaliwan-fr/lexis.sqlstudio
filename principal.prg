&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : analyser, concevoir, documenter et maintenir des systèmes SQL complexes.
&&
&&   wdlexisrt principal.prg [dossier_du_projet] [--demo] [-S serveur,port] [-U compte] [-d base] [fichiers.sql…]
&&   wdlexisrt principal.prg -S serveur,port -U compte -d base -Q "requête" | -i fichier.sql     (mode texte)
&&
&& Pas d'arbre de projet ni d'éditeur de texte au centre : tout est un nœud graphique sur une
&& carte fractale (zoom continu de l'entreprise jusqu'à l'instruction SQL), avec un réseau de
&& dépendances, un éditeur hybride à blocs (5 vues) et un assistant.
&&
&& Fichiers (le runtime les charge tous) :
&&   principal.prg      fenêtre, barre d'outils, panneaux, fiche, recherche, commandes
&&   menus.prg          menus et raccourcis, dialogues d'importation et de conception, à propos
&&   entrepot.prg       projet DuckDB (studio.duckdb), réglages, outils de texte
&&   catalogue.prg      genres de nœuds, couches, familles de blocs, thème
&&   modele.prg         modèle en mémoire, disposition fractale
&&   carte.prg          carte fractale (zoom sémantique, liens agrégés, mini-carte, niveaux)
&&   reseau.prg         réseau de dépendances amont / aval
&&   blocs.prg          moteur de blocs : SQL -> graphe -> SQL (T-SQL, PSQL, PL/pgSQL)
&&   editeur.prg        éditeur hybride : graphique, SQL, dépendances, documentation, IA
&&   importation.prg    AtlasSQL, VulcainSQL, DuckDB, scripts, SQL Server et Firebird en direct
&&   analyses.prg       cycles, code mort, inutilisés, dépendances cachées, processus
&&   ia.prg             assistant : moteur intégré + modèle local GGUF ou serveur OpenAI
&&   documentation.prg  documentation Markdown, export, schéma fonctionnel
&&   demo.prg           patrimoine de démonstration (fictif)
&&   serveur.prg        onglet Serveur : connexion, scripts, exécution, résultats, arbre des volumes, conseils
&&   explorateur.prg    onglet Serveur : explorateur, actions, outils, lien avec la carte
&&   debogueur.prg      onglet Serveur : débogueur T-SQL pas à pas
&&   fils/session.lx    code du fil d'une session SQL (protocole TDS)

ui = paquet("interface")
REG = LIRE_REGLAGES()
STU = {}
W = {pages = {}}
SF = nul
ED_INIT()
RE_INIT()
SV_INIT()
DG_INIT()

&& arguments : [dossier] [--demo] [-S serveur,port] [-U compte] [-d base] [-N] [-Q requête | -i fichier] [fichiers.sql]
&& mot de passe : variable SQLNIM_MDP (ou -P, visible dans la liste des processus), sinon demandé
depart = nul
option_demo = faux
ARG = {srv = nul, cpt = nul, mdp = systeme.env("SQLNIM_MDP"), base = nul, tls = faux, q = nul, i = nul, fichiers = {}}
saute = faux
pour k = 1 a #systeme.args
  locale a = systeme.args[k]
  locale suite = systeme.args[k + 1]
  si saute
    saute = faux
    boucler
  finsi
  saute = vrai
  faire cas
  cas a = "-S"
    ARG.srv = suite
  cas a = "-U"
    ARG.cpt = suite
  cas a = "-P"
    ARG.mdp = suite
  cas a = "-d"
    ARG.base = suite
  cas a = "-Q"
    ARG.q = suite
  cas a = "-i"
    ARG.i = suite
  autrement
    saute = faux
    si a = "--demo"
      option_demo = vrai
    sinonsi a = "-N"
      ARG.tls = vrai
    sinonsi finitpar(minuscule(a), ".sql")
      inserer(ARG.fichiers, a)
    sinonsi depart = nul et non commencepar(a, "-") et non finitpar(minuscule(a), ".prg")
      depart = a
    finsi
  fincas
suivant
si ARG.q <> nul ou ARG.i <> nul
  && mode texte : pas de fenêtre, code de retour 1 en cas d'erreur
  locale adr = SV_ADRESSE(ARG.srv)
  locale txt = sisinon(ARG.q <> nul, ARG.q, "")
  si ARG.i <> nul
    txt = remplacertexte(fichier.lire(ARG.i), car(65279), "")
  finsi
  systeme.quitter(SV_TEXTE_LOT({hote = adr.hote, port = adr.port, utilisateur = sisinon(ARG.cpt = nul, "sa", ARG.cpt), motdepasse = sisinon(ARG.mdp = nul, "", ARG.mdp), ;
                                base = sisinon(ARG.base = nul, "master", ARG.base), tls = ARG.tls}, txt))
finsi
si depart = nul ou depart = ""
  depart = REG.projet
finsi
si depart = nul ou depart = ""
  depart = fichier.joindre(fichier.dossierperso(), "SQLStudio", "Projet")
finsi
STU.dossier = fichier.absolu(depart)
OUVRIR_STUDIO(STU.dossier)
REG.projet = STU.dossier
ECRIRE_REGLAGES()
si option_demo et valeursql("select count(*) from noeuds") = 0
  DM_CHARGER()
finsi
ST_CHARGER()

essayer
  ui.icone(fichier.joindre(systeme.dossierprogramme(), "sqlstudio.png"))
capturer e
finessayer
fen = ui.fenetre{titre = "SQL Studio - " + fichier.nom(STU.dossier), largeur = 1500, hauteur = 920, disposition = "bordure", ;
                 sombre = REG.sombre, etat = "agrandie", densite = "compacte"}
fen.marge = 0
fen.espacement = 0
fen.surfermeture = @FERMETURE
fen.surtouchebas = @RACCOURCI

barre_menu = fen:ajouter(ui.barremenu())
CONSTRUIRE_MENUS(barre_menu)
barre_menu.surselection = @MENU

&& barre d'outils : marque, recherche, niveaux, actions
barre = fen:ajouter(ui.rangee())
barre.ancrage = "haut"
barre.marge = 4
barre.espacement = 4
logo = barre:ajouter(ui.etiquette("◉ SQL Studio"))
logo.couleur = "#38BDF8"
ESPACE_BARRE(barre)
W.recherche = barre:ajouter(ui.saisie{indication = "Rechercher un objet, un module… (Ctrl+K)"})
W.recherche.largeurfixe = 300
W.recherche.surchangement = @RECHERCHE
W.recherche.surtouchebas = @RECHERCHE_TOUCHE
ESPACE_BARRE(barre)
W.niveaux = {}
noms_niveaux = {"Entreprise", "Modules", "Sous-modules", "Objets", "Flux", "SQL"}
pour k = 0 a 5
  locale b = barre:ajouter(ui.bouton(chaine(k) + " " + noms_niveaux[k + 1], {plat = vrai}))
  b.nom = "niveau" + k
  b.surclic = @NIVEAU_CLIC
  b.infobulle = "Niveau " + k + " : " + NIVEAUX()[k + 1] + " (Ctrl+" + (k + 1) + ")"
  inserer(W.niveaux, b)
suivant
ESPACE_BARRE(barre)
OUTIL(barre, "⇣ Importer", @CMD_IMPORTER, "Importer un patrimoine : projet AtlasSQL / VulcainSQL, base DuckDB, scripts, SQL Server, Firebird")
OUTIL(barre, "✦ Concevoir", @CMD_CONCEVOIR, "Générer une procédure complète à partir d'une description métier")
OUTIL(barre, "◎ Analyses", @CMD_VOIR_ANALYSES, "Cycles, code mort, objets inutilisés, dépendances cachées")
OUTIL(barre, "☰ Processus", @CMD_SCHEMA, "Schéma fonctionnel : processus métier de bout en bout")
W.espace = barre:ajouter(ui.etiquette(""))
W.espace.poids = 1
OUTIL(barre, "◑", @CMD_THEME, "Thème sombre / clair")
OUTIL(barre, "▤", @CMD_PANNEAU, "Afficher / masquer la fiche (panneau de droite)")

&& barre d'état
pied = fen:ajouter(ui.rangee())
pied.ancrage = "bas"
pied.marge = 2
pied.espacement = 12
pied.hauteurfixe = 22
W.etat = pied:ajouter(ui.etiquette("Prêt"))
W.etat.poids = 1
W.etat.couleur = "#94A3B8"
W.info = pied:ajouter(ui.etiquette(""))
W.info.couleur = "#64748B"

&& zone centrale | fiche
W.sep = fen:ajouter(ui.separateur{vertical = vrai, position = 0.78})
W.sep.ancrage = "centre"
W.vues = W.sep:ajouter(ui.onglets())
W.vues.surchangement = @VUE_CHANGEE
W.p_carte = AJOUTER_PAGE("▦ Carte")
W.carte = W.p_carte:ajouter(ui.toile{mode = "lecture", clavier = vrai})
W.carte.ancrage = "centre"
W.p_reseau = AJOUTER_PAGE("⇄ Réseau")
STU.reseau = RE_CREER(W.p_reseau, vrai)
W.p_analyses = AJOUTER_PAGE("◎ Analyses")
locale ba = W.p_analyses:ajouter(ui.rangee())
ba.ancrage = "haut"
ba.marge = 4
OUTIL(ba, "↻ Relancer les analyses", @CMD_ANALYSER, "Recalculer cycles, code mort, inutilisés, dépendances cachées (F5)")
OUTIL(ba, "Exporter la documentation…", @CMD_EXPORTER_DOC, "Dossier Markdown : index, modules, objets, analyses, schéma fonctionnel")
W.analyses = W.p_analyses:ajouter(ui.markdown(""))
W.analyses.ancrage = "centre"
W.analyses.surselection = @LIEN
W.p_schema = AJOUTER_PAGE("☰ Processus")
SF_CREER(W.p_schema)
W.p_serveur = AJOUTER_PAGE("⛁ Serveur")
SV_CREER(W.p_serveur)

&& panneau de droite : fiche du nœud sélectionné, résultats de recherche
W.droite = W.sep:ajouter(ui.onglets())
locale pf = W.droite:ajouterpage("Fiche", "bordure")
locale bf = pf:ajouter(ui.rangee())
bf.ancrage = "haut"
bf.marge = 3
bf.espacement = 2
OUTIL(bf, "✎ Éditeur", @FICHE_EDITEUR, "Ouvrir l'éditeur hybride (blocs, SQL, dépendances, documentation, IA)")
OUTIL(bf, "⇄ Réseau", @FICHE_RESEAU, "Réseau de dépendances amont / aval")
OUTIL(bf, "⌖ Centrer", @FICHE_CENTRER, "Centrer la carte sur ce nœud")
OUTIL(bf, "✦ Expliquer", @FICHE_EXPLIQUER, "Explication par l'assistant")
W.fiche = pf:ajouter(ui.markdown(ACCUEIL()))
W.fiche.ancrage = "centre"
W.fiche.surselection = @LIEN
locale pr = W.droite:ajouterpage("Recherche", "bordure")
W.resultats = pr:ajouter(ui.liste())
W.resultats.ancrage = "centre"
W.resultats.surselection = @RESULTAT_CHOIX
W.resultats.surdoubleclic = @RESULTAT_DOUBLE
STU.resultats = {}

CA_INIT(W.carte)
INFO_PROJET()
si STU.racine = nul
  STATUT("Projet vide : Fichier › Démonstration, ou ⇣ Importer.")
sinon
  STATUT("Molette : zoom · glisser : déplacer · double-clic : entrer / ouvrir · clic droit : actions · Ctrl+K : chercher")
finsi
si ARG.srv <> nul et ARG.mdp <> nul
  SV_MONTRER()
  essayer
    locale adr2 = SV_ADRESSE(ARG.srv)
    SV_CONNECTER({hote = adr2.hote, port = adr2.port, utilisateur = sisinon(ARG.cpt = nul, "sa", ARG.cpt), motdepasse = ARG.mdp, base = sisinon(ARG.base = nul, "master", ARG.base), tls = ARG.tls})
  capturer e
    SV_DIRE("Connexion impossible : " + SV_MSG(e))
  finessayer
finsi
pour chaque f dans ARG.fichiers
  SV_OUVRIR(fichier.absolu(f))
suivant
ui.executer()

&&
&& Utilitaires d'interface
&&

fonction OUTIL(conteneur, libelle, proc, infobulle)
  locale b = conteneur:ajouter(ui.bouton(libelle, {plat = vrai}))
  b.surclic = proc
  si infobulle <> nul
    b.infobulle = infobulle
  finsi
retourner b

procedure ESPACE_BARRE(barre_)
  locale e = barre_:ajouter(ui.etiquette(""))
  e.largeurfixe = 8
retourner

procedure DBG(m)
  && trace de mise au point (variable d'environnement STUDIO_DEBUG)
  si systeme.env("STUDIO_DEBUG") <> nul
    fichier.ajouter(fichier.joindre(fichier.dossiertemp(), "studio_debug.log"), heure() + " " + chaine(m) + car(10))
  finsi
retourner

procedure STATUT(m)
  essayer
    W.etat.valeur = chaine(m)
  capturer e
  finessayer
retourner

procedure INFO_PROJET()
  locale n = valeursql("select count(*) from noeuds where niveau >= 3")
  locale l = valeursql("select count(*) from liens")
  W.info.valeur = fichier.nom(STU.dossier) + " · " + n + " objets · " + l + " liens · IA : " + IA_LIBELLE_MOTEUR()
retourner

procedure EV_SCENE(tl, ev)
  && les événements de souris arrivent en coordonnées de fenêtre : on les ramène à la toile
  si ev = nul ou ev.x = nul ou ev.y = nul ou tl = nul
    retourner
  finsi
  essayer
    locale p = tl:versscene(ev.x, ev.y)
    ev.x = p.x
    ev.y = p.y
  capturer e
  finessayer
retourner

fonction TOUCHES()
retourner {entree = 13, echap = 27, retour = 8, tab = 9, suppr = 127, droite = 1073741903, gauche = 1073741904, ;
           bas = 1073741905, haut = 1073741906, debut = 1073741898, fin = 1073741901, pageh = 1073741899, ;
           pageb = 1073741902, f1 = 1073741882, f5 = 1073741886, pave_entree = 1073741912}

fonction MODS(ev)
  locale m = sisinon(ev = nul ou ev.modificateurs = nul, 0, ev.modificateurs)
  locale ctrl = (m % 256) >= 64
  locale gui = (m % 2048) >= 1024
  locale maj = (m % 4) >= 1
  locale alt = (m % 1024) >= 256
retourner {cmd = ctrl ou gui, maj = maj, alt = alt}

&&
&& Pages de la zone centrale (carte, réseau, analyses, processus, éditeurs)
&&

fonction AJOUTER_PAGE(titre)
  locale p = W.vues:ajouterpage(titre, "bordure")
  inserer(W.pages, p)
retourner p

fonction VUE_ACTIVE()
  && index de l'onglet actif (la propriété est rendue sous forme de texte)
retourner valeur(chaine(W.vues.valeur))

fonction PAGE_ACTIVE()
  locale i = VUE_ACTIVE()
  si i = nul ou i < 1 ou i > #W.pages
    retourner nul
  finsi
retourner W.pages[i]

procedure ACTIVER_PAGE(p)
  pour i = 1 a #W.pages
    si W.pages[i] = p
      W.vues.valeur = i
      VUE_CHANGEE(nul)
      retourner
    finsi
  suivant
retourner

procedure FERMER_PAGE(p)
  locale garde = {}
  pour chaque x dans W.pages
    si x <> p
      inserer(garde, x)
    finsi
  suivant
  W.pages = garde
  W.vues.valeur = 1
  essayer
    p:detruire()
  capturer e
    STATUT("Fermeture de l'onglet : " + e)
  finessayer
  VUE_CHANGEE(nul)
retourner

procedure VUE_CHANGEE(ev)
  locale i = VUE_ACTIVE()
  PANNEAU_SELON_VUE(i)
  faire cas
  cas i = 1
    STU.sale = vrai
  cas i = 2
    STU.reseau.sale = vrai
    si STU.reseau.focus = nul et STU.sel <> nul
      RE_FOCUS(STU.reseau, STU.sel)
    finsi
  cas i = 3
    W.analyses.valeur = MD(AN_RAPPORT())
  cas i = 4
    SF_RENDRE()
  cas i = 5
    SV.ed:focus()
  autrement
    locale doc = ED_COURANT()
    si doc <> nul
      doc.sale = vrai
      BL_NUMEROTER(doc.M)
      si doc.parent_doc = nul et ED_RACINE(doc).modifie
        ED_MAJ_SQL(doc)
      finsi
    finsi
  fincas
retourner

procedure PANNEAU_SELON_VUE(i)
  && l'onglet Serveur prend toute la largeur : la fiche se replie, puis revient avec les autres onglets
  si i = 5 et W.fiche_avant = nul
    W.fiche_avant = nombre(W.sep.valeur)
    W.sep.valeur = 0.995
  sinonsi i <> 5 et W.fiche_avant <> nul
    W.sep.valeur = W.fiche_avant
    W.fiche_avant = nul
    STU.sale = vrai
  finsi
retourner

procedure NIVEAU_UI(n)
  && le niveau courant est mis en évidence dans la barre d'outils
  si W.niveau_affiche = n
    retourner
  finsi
  W.niveau_affiche = n
  pour k = 1 a #W.niveaux
    essayer
      W.niveaux[k].couleur = sisinon(k - 1 = n, "#38BDF8", "#94A3B8")
    capturer e
    finessayer
  suivant
retourner

procedure NIVEAU_CLIC(ev)
  locale k = valeur(remplacertexte(ev.id.nom, "niveau", ""))
  CA_NIVEAU(k)
retourner

procedure TRACER_ARIANE()
  STU.sale = vrai
retourner

procedure RECHARGER()
  ST_CHARGER()
  STU.sale = vrai
  SF = sisinon(SF = nul, nul, SF)
  si SF <> nul
    SF.calcule = faux
  finsi
  si STU.reseau.focus <> nul et ST_NOEUD(STU.reseau.focus) <> nul
    RE_FOCUS(STU.reseau, STU.reseau.focus)
  finsi
  si VUE_ACTIVE() = 3
    W.analyses.valeur = MD(AN_RAPPORT())
  finsi
  INFO_PROJET()
  SELECTION_CHANGEE()
retourner

&&
&& Fiche du nœud sélectionné
&&

fonction ACCUEIL()
retourner "# SQL Studio" + car(10) + car(10) + ;
  "Tout le patrimoine SQL sur une seule carte, du **niveau 0** (l'entreprise) au **niveau 5** (l'instruction SQL)." + car(10) + car(10) + ;
  "- **Molette** : zoom continu, autour du pointeur" + car(10) + ;
  "- **Glisser** : se déplacer · **Origine** : vue globale" + car(10) + ;
  "- **Double-clic** : entrer dans un module, ouvrir l'éditeur d'un objet" + car(10) + ;
  "- **Clic droit** : réseau de dépendances, explication, documentation" + car(10) + ;
  "- **Ctrl+K** : rechercher · **Ctrl+1…6** : niveaux 0 à 5" + car(10) + car(10) + ;
  "Les procédures complexes s'affichent comme des **dossiers** : leurs blocs s'ouvrent dans une vue graphique."

procedure SELECTION_CHANGEE()
  locale nd = ST_NOEUD(STU.sel)
  si nd = nul
    W.fiche.valeur = ACCUEIL()
    retourner
  finsi
  W.fiche.valeur = MD(FICHE(nd))
retourner

fonction FICHE(nd)
  locale info = GENRE_INFO(nd.genre)
  locale L = {"## " + info.ico + " " + nd.nom, ""}
  locale ch = {}
  pour chaque x dans ST_CHEMIN(nd)
    si x.id <> nd.id
      inserer(ch, "[" + x.nom + "](noeud:" + x.id + ")")
    finsi
  suivant
  inserer(L, "**" + info.lib + "**" + sisinon(#ch = 0, "", " · " + joindre(ch, " › ")))
  inserer(L, "")
  si EST_CONTENEUR(nd.genre) et nd.genre <> "PAQUETAGE"
    && la fiche d'un conteneur : sa documentation (qui porte déjà le titre)
    retourner remplacertexte(DOC_CONTENEUR(nd), "# " + info.ico + " " + nd.nom, "## " + info.ico + " " + nd.nom + car(10) + car(10) + joindre(ch, " › "))
  finsi
  si nd.description <> nul et nd.description <> ""
    inserer(L, "> " + nd.description)
    inserer(L, "")
  finsi
  locale m = {}
  si nd.dialecte <> nul
    inserer(m, ED_NOM_DIALECTE(nd.dialecte))
  finsi
  si nd.lignes_code <> nul et nd.lignes_code > 0
    inserer(m, nd.lignes_code + " lignes de code")
  finsi
  si nd.complexite <> nul
    inserer(m, "complexité " + nd.complexite)
  finsi
  si nd.nb_lignes <> nul
    inserer(m, NB(nd.nb_lignes) + " lignes de données")
  finsi
  si #m > 0
    inserer(L, "- " + joindre(m, " · "))
  finsi
  si ST_DOSSIER_INTELLIGENT(nd)
    inserer(L, "- 📁 *dossier intelligent : double-clic pour ouvrir ses blocs*")
  finsi
  && liens
  locale amont = {}
  pour chaque lk dans ST_ENTRANTS(nd.id)
    locale x = ST_NOEUD(lk.de)
    si x <> nul
      inserer(amont, "[" + x.nom + "](noeud:" + x.id + ") *" + minuscule(lk.nature) + "*" + sisinon(lk.cachee, " (caché)", ""))
    finsi
  suivant
  locale aval = {}
  pour chaque lk dans ST_SORTANTS(nd.id)
    locale x = ST_NOEUD(lk.vers)
    si x <> nul
      inserer(aval, "[" + x.nom + "](noeud:" + x.id + ") *" + minuscule(lk.nature) + "*" + sisinon(lk.cachee, " (caché)", ""))
    finsi
  suivant
  inserer(L, "")
  inserer(L, "#### Amont (" + #amont + ")")
  inserer(L, sisinon(#amont = 0, "—", joindre(amont, " · ")))
  inserer(L, "")
  inserer(L, "#### Aval (" + #aval + ")")
  inserer(L, sisinon(#aval = 0, "—", joindre(aval, " · ")))
  locale cs = requete("select genre, niveau, message, detail from constats where noeud = ? order by niveau", nd.id)
  si #cs > 0
    inserer(L, "")
    inserer(L, "#### Constats")
    pour chaque c dans cs
      inserer(L, "- " + sisinon(c.niveau = "erreur", "⛔ ", sisinon(c.niveau = "avertissement", "⚠ ", "ℹ ")) + c.message + ;
                 sisinon(c.detail = nul ou c.detail = "", "", " — " + MDCODE(COURT(c.detail, 100))))
    suivant
  finsi
  si nd.genre = "TABLE" ou nd.genre = "VUE"
    locale cols = ST_COLONNES(nd.id)
    si #cols > 0
      inserer(L, "")
      inserer(L, "#### Colonnes (" + #cols + ")")
      pour chaque c dans cols
        inserer(L, "- " + sisinon(c.pk, "**" + c.nom + "** (PK)", c.nom) + " " + MDCODE(sisinon(c.type_ = nul, "", c.type_)) + ;
                   sisinon(c.fk_vers <> nul et c.fk_vers <> "", " → " + c.fk_vers, ""))
      suivant
    finsi
  finsi
  locale d = valeursql("select doc from noeuds where id = ?", nd.id)
  si d <> nul et d <> ""
    inserer(L, "")
    inserer(L, "#### Documentation")
    inserer(L, COURT(d, 1500))
  finsi
retourner joindre(L, car(10))

procedure LIEN(ev)
  locale u = ev.texte
  si u = nul
    retourner
  finsi
  si commencepar(u, "noeud:")
    locale id = valeur(souschaine(u, 7))
    STU.sel = id
    CA_ALLER(id, faux)
  finsi
retourner

procedure FICHE_EDITEUR(ev)
  locale nd = ST_NOEUD(STU.sel)
  si nd = nul
    retourner
  finsi
  si nd.a_code
    ED_OUVRIR(nd.id, nul)
  sinon
    STATUT(nd.nom + " n'a pas de code : sa fiche, ses colonnes et ses liens sont dans le panneau de droite.")
  finsi
retourner

procedure FICHE_RESEAU(ev)
  si STU.sel <> nul
    RE_MONTRER(STU.sel)
  finsi
retourner

procedure FICHE_CENTRER(ev)
  si STU.sel <> nul
    CA_ALLER(STU.sel, faux)
  finsi
retourner

procedure FICHE_EXPLIQUER(ev)
  si STU.sel <> nul
    IA_PANNEAU_ACTION("expliquer", STU.sel)
  finsi
retourner

&&
&& Recherche instantanée
&&

procedure RECHERCHE(ev)
  locale q = rogner(W.recherche.valeur)
  W.resultats:vider()
  STU.resultats = {}
  si #q < 2
    retourner
  finsi
  pour chaque nd dans ST_RECHERCHER(q, 60)
    W.resultats:ajouter(GENRE_INFO(nd.genre).ico + "  " + nd.nom + "   —   " + GENRE_INFO(nd.genre).lib + sisinon(nd.module = nul ou nd.genre = "MODULE", "", " · " + nd.module))
    inserer(STU.resultats, nd.id)
  suivant
  W.droite.valeur = 2
retourner

procedure RECHERCHE_TOUCHE(ev)
  si (ev.touche = 13 ou ev.touche = 1073741912) et #STU.resultats > 0
    CA_ALLER(STU.resultats[1], faux)
    W.droite.valeur = 1
  sinonsi ev.touche = 27
    W.recherche.valeur = ""
    W.carte:focus()
  finsi
retourner

procedure RESULTAT_CHOIX(ev)
  locale i = W.resultats:selection()
  si type(i) = "table"
    i = i[1]
  finsi
  si i <> nul et i >= 1 et i <= #STU.resultats
    STU.sel = STU.resultats[i]
    CA_ALLER(STU.sel, faux)
  finsi
retourner

procedure RESULTAT_DOUBLE(ev)
  locale nd = ST_NOEUD(STU.sel)
  si nd <> nul et nd.a_code
    ED_OUVRIR(nd.id, nul)
  finsi
retourner

&&
&& Commandes
&&

procedure CMD_DEMO(ev)
  si valeursql("select count(*) from noeuds where source in (select id from sources where genre = 'Démonstration')") > 0
    STATUT("La démonstration est déjà dans ce projet.")
    retourner
  finsi
  STATUT("Création du patrimoine de démonstration…")
  DM_CHARGER()
  RECHARGER()
  STU.cadre_initial = faux
  STATUT("Démonstration chargée : zoomez dans un module, double-cliquez sur une procédure.")
retourner

procedure CMD_ANALYSER(ev)
  STATUT("Analyses en cours…")
  AN_ANALYSER()
  RECHARGER()
  STATUT("Analyses terminées : " + valeursql("select count(*) from constats") + " constats.")
retourner

procedure CMD_VOIR_ANALYSES(ev)
  W.vues.valeur = 3
  VUE_CHANGEE(nul)
retourner

procedure CMD_SCHEMA(ev)
  W.vues.valeur = 4
  SF.calcule = faux
  VUE_CHANGEE(nul)
retourner

procedure CMD_SERVEUR(ev)
  SV_MONTRER()
  VUE_CHANGEE(nul)
  si SV.ctl = nul
    SV_DIALOGUE(nul)
  finsi
retourner

procedure CMD_EXPORTER_DOC(ev)
  locale p = ui.enregistrerfichier{titre = "Dossier de la documentation (choisissez index.md)", nom = "index.md", filtre = "Markdown|*.md"}
  si p = nul
    retourner
  finsi
  locale d = fichier.dossier(p)
  STATUT("Export de la documentation…")
  DOC_EXPORTER(fichier.joindre(d, "documentation_" + DOC_NOM_FICHIER(fichier.nom(STU.dossier))))
retourner

procedure CMD_THEME(ev)
  REG.sombre = non REG.sombre
  ECRIRE_REGLAGES()
  essayer
    fen:fixertheme("natif", REG.sombre, "compacte")
  capturer e
  finessayer
  STU.sale = vrai
  STU.reseau.sale = vrai
  pour chaque d dans ED.docs
    d.sale = vrai
  suivant
  SF_RENDRE()
retourner

procedure CMD_PANNEAU(ev)
  si nombre(W.sep.valeur) > 0.97
    W.sep.valeur = 0.78
  sinon
    W.sep.valeur = 0.995
  finsi
  STU.sale = vrai
retourner

procedure FERMETURE(ev)
  locale n = 0
  pour chaque d dans ED.docs
    si d.modifie et d.parent_doc = nul
      n += 1
    finsi
  suivant
  si n > 0
    si non ui.confirmer(n + " éditeur(s) contiennent des modifications non enregistrées. Quitter quand même ?")
      ev:arreter()
      retourner
    finsi
  finsi
  locale ns = 0
  pour chaque x dans SV.docs
    si non x.lect et SV.ed:modifie(x.uid) et rogner(SV.ed:texte(x.uid)) <> ""
      ns += 1
    finsi
  suivant
  si ns > 0
    si non ui.confirmer(ns + " script(s) SQL ne sont pas enregistrés. Quitter quand même ?")
      ev:arreter()
      retourner
    finsi
  finsi
  SV_FERMER_SESSIONS()
  ECRIRE_REGLAGES()
retourner
