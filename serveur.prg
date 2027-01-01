&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : onglet Serveur — atelier SQL relié à serveur[.exe] (le serveur SQL en Nim) ou à SQL Server.
&&
&& Il reprend toutes les possibilités de la console : un script par onglet et une session par script, GO,
&& annulation, résultats et exports, messages, arbre des volumes, conseils, débogueur (debogueur.prg),
&& explorateur, actions et outils (explorateur.prg).
&&
&& Une session est un fil (fils/session.lx, protocole TDS écrit en Lexis+) : l'interface n'attend jamais une
&& requête. SV_TIC relève les messages des fils. SV.ctl est une session de service, pour l'explorateur, la
&& saisie assistée et le débogueur. Aucun mot de passe n'est enregistré.

fonction SV_MAX()
  && lignes gardées par jeu de résultats (export compris), et lignes montrées dans la grille
retourner {garde = 100000, grille = 5000}

procedure SV_INIT()
  globale SV
  globale NUL0
  NUL0 = car(0)
  SV = {cnx = nul, ctl = nul, ctlocc = faux, nim = faux, docs = {}, mesure = faux, entic = faux, code = nul, numero = 0, meta = nul, ;
        metabase = "", touche = "", touchet = -1, recherche = {texte = "", remplacement = "", casse = faux, motentier = faux}, dernier = nul}
retourner

&&
&& Construction de l'onglet
&&

fonction SV_ICONE(barre, icone, libelle, bulle, proc)
  locale b = barre:ajouter(ui.bouton(libelle, {icone = icone, bulle = bulle}))
  b.surclic = proc
retourner b

procedure SV_CREER(page)
  SV.page = page
  locale barre = page:ajouter(ui.rangee())
  barre.ancrage = "haut"
  barre.marge = 4
  barre.espacement = 3
  SV.bcnx = OUTIL(barre, "⛁ Connecter…", @SV_DIALOGUE, "Se connecter à serveur.exe (serveur SQL en Nim) ou à SQL Server")
  SV.lcnx = barre:ajouter(ui.etiquette("non connecté"))
  SV.lcnx.couleur = "#94A3B8"
  ESPACE_BARRE(barre)
  SV.cbase = barre:ajouter(ui.combo())
  SV.cbase.largeurfixe = 170
  SV.cbase.infobulle = "Base du script affiché"
  SV.cbase.surselection = @SV_BASE_CHOISIE
  ESPACE_BARRE(barre)
  SV_ICONE(barre, "executer", "Exécuter", "Exécuter la sélection, ou tout le script (F5)", @SV_EXECUTER_EV)
  SV_ICONE(barre, "arreter", "Arrêter", "Annuler l'exécution en cours, ou arrêter le débogage (Maj+F5)", @SV_ARRETER_EV)
  SV.bmes = OUTIL(barre, "◷ Mesurer", @SV_MESURER_EV, "Arbre des volumes et conseils à la prochaine exécution (F7)")
  ESPACE_BARRE(barre)
  OUTIL(barre, "⚑ Déboguer", @DG_DEMARRER_EV, "Exécuter le script pas à pas (Alt+F5) ; F9 pose un point d'arrêt")
  SV_ICONE(barre, "pasapas", "Pas", "Pas principal (F10)", @DG_PAS_EV)
  OUTIL(barre, "⤵ Entrer", @DG_ENTRER_EV, "Entrer dans la procédure, la fonction ou le déclencheur appelé (F11)")
  OUTIL(barre, "⤴ Sortir", @DG_SORTIR_EV, "Finir le module et revenir à l'appelant (Maj+F11)")
  ESPACE_BARRE(barre)
  SV_ICONE(barre, "nouveau", "Nouveau", "Nouveau script (Ctrl+N)", @SV_NOUVEAU_EV)
  SV_ICONE(barre, "ouvrir", "Ouvrir", "Ouvrir un fichier .sql (Ctrl+O)", @SV_OUVRIR_EV)
  SV_ICONE(barre, "enregistrer", "Enregistrer", "Enregistrer le script (Ctrl+S)", @SV_ENREGISTRER_EV)
  SV.etat = barre:ajouter(ui.etiquette(""))
  SV.etat.poids = 1
  SV.etat.couleur = "#94A3B8"
  && explorateur | scripts au-dessus du volet
  locale sep = page:ajouter(ui.separateur{vertical = vrai, position = 0.23})
  sep.ancrage = "centre"
  EX_CREER(sep)
  locale sd = sep:ajouter(ui.separateur{vertical = faux, position = 0.52})
  SV.ed = sd:ajouter(ui.editeur{minicarte = faux, onglets = vrai})
  SV.ed:accueil({"Atelier SQL", "⛁ Connecter… puis Ctrl+N : un script, une session", "F5 exécuter · F7 mesurer · Alt+F5 déboguer · F12 définition"})
  SV.ed.surselection = @SV_SIGNAL
  SV.ed.surchangement = @SV_TEXTE_CHANGE
  SV.bas = sd:ajouter(ui.onglets())
  SV.bas.surchangement = @SV_VOLET_CHANGE
  && 1 · résultats
  locale p1 = SV.bas:ajouterpage("Résultats", "bordure")
  locale b1 = p1:ajouter(ui.rangee())
  b1.ancrage = "haut"
  b1.marge = 2
  b1.espacement = 3
  SV.bprec = OUTIL(b1, "‹", @SV_PRECEDENT, "Jeu de résultats précédent")
  SV.lres = b1:ajouter(ui.etiquette("Aucun résultat"))
  SV.bsuiv = OUTIL(b1, "›", @SV_SUIVANT, "Jeu de résultats suivant")
  locale e1 = b1:ajouter(ui.etiquette(""))
  e1.poids = 1
  OUTIL(b1, "Cellule entière", @SV_CELLULE_EV, "Affiche la cellule choisie en entier (double-clic)")
  OUTIL(b1, "Copier", @SV_COPIER_EV, "Copier la cellule choisie")
  OUTIL(b1, "Copier tout", @SV_COPIER_TOUT_EV, "Copier le résultat, prêt à coller dans un tableur")
  OUTIL(b1, "Exporter…", @SV_EXPORTER_EV, "Exporter le résultat : .csv, .tsv ou .json")
  SV.zres = p1:ajouter(ui.conteneur("bordure"))
  SV.zres.ancrage = "centre"
  && 2 · messages
  locale p2 = SV.bas:ajouterpage("Messages", "bordure")
  SV.gmsg = p2:ajouter(ui.grille())
  SV.gmsg.ancrage = "centre"
  SV.gmsg:ajoutercolonne{nom = "g", titre = " ", largeur = 44}
  SV.gmsg:ajoutercolonne{nom = "ligne", titre = "Ligne", largeur = 80}
  SV.gmsg:ajoutercolonne{nom = "msg", titre = "Message", largeur = 1400}
  SV.gmsg:ajouterformat("g", "=", "✖", {texte = "#F87171", ligneentiere = vrai})
  SV.gmsg.surdoubleclic = @SV_MESSAGE_DOUBLE
  && 3 · arbre des volumes
  locale p3 = SV.bas:ajouterpage("Arbre", "bordure")
  SV.ldet = p3:ajouter(ui.etiquette("Activez ◷ Mesurer (F7), puis exécutez : les volumes de chaque étape s'affichent ici."))
  SV.ldet.ancrage = "bas"
  SV.ldet.couleur = "#94A3B8"
  SV.garb = p3:ajouter(ui.grille())
  SV.garb.ancrage = "centre"
  pour chaque c dans SV_COLONNES_ARBRE()
    SV.garb:ajoutercolonne{nom = c[1], titre = c[2], largeur = c[3], genre = c[4]}
  suivant
  SV.garb:ajouterformat("part", ">", 15, {texte = "#FBBF24", ligneentiere = vrai})
  SV.garb:ajouterformat("part", ">", 50, {texte = "#F87171", ligneentiere = vrai})
  SV.garb.surselection = @SV_ARBRE_CHOIX
  SV.garb.surdoubleclic = @SV_ARBRE_DOUBLE
  && 4 · conseils
  locale p4 = SV.bas:ajouterpage("Conseils", "bordure")
  locale s4 = p4:ajouter(ui.separateur{vertical = vrai, position = 0.45})
  s4.ancrage = "centre"
  SV.gcon = s4:ajouter(ui.grille())
  pour chaque c dans {{"p", "Pri.", 60}, {"type", "Type", 130}, {"objet", "Objet", 170}, {"constat", "Constat", 420}}
    SV.gcon:ajoutercolonne{nom = c[1], titre = c[2], largeur = c[3]}
  suivant
  SV.gcon.surselection = @SV_CONSEIL_CHOIX
  locale d4 = s4:ajouter(ui.conteneur("bordure"))
  locale b4 = d4:ajouter(ui.rangee())
  b4.ancrage = "haut"
  OUTIL(b4, "Ouvrir le script proposé", @SV_CONSEIL_SCRIPT, "Ouvre dans un nouvel onglet le script du conseil choisi")
  SV.mcon = d4:ajouter(ui.markdown("Les conseils suivent une exécution mesurée (F7)."))
  SV.mcon.ancrage = "centre"
  && 5 · débogage
  DG_CREER(SV.bas:ajouterpage("Débogage", "bordure"))
  SV.minuterie = ui.minuterie(30, @SV_TIC, vrai)
  SV_RAFRAICHIR()
retourner

fonction SV_COLONNES_ARBRE()
  && nom, titre, largeur, genre, colonne du serveur
retourner {{"op", "Opération", 400, "texte", "Arbre"}, {"ex", "Exéc.", 75, "nombre", "Executions"}, {"lues", "Lues", 85, "nombre", "LignesLues"}, ;
           {"fil", "Filtrées", 95, "nombre", "LignesFiltrees"}, {"prod", "Produites", 105, "nombre", "LignesProduites"}, ;
           {"slues", "Σ lues", 95, "nombre", "CumulLignesLues"}, {"sdisq", "Σ disque", 100, "nombre", "CumulPagesDisque"}, ;
           {"ms", "ms", 85, "nombre", "DureeMs"}, {"propre", "propre", 90, "nombre", "DureePropreMs"}, {"part", "Part %", 80, "nombre", ""}, ;
           {"barre", "", 110, "texte", ""}}

&&
&& Connexion
&&

fonction SV_ADRESSE(texte_)
  && « serveur,port », « serveur:port » ou « serveur »
  locale t = rogner(sisinon(texte_ = nul, "", texte_))
  locale p = decouper(remplacertexte(t, ":", ","), ",")
  locale h = rogner(p[1])
  si h = "" ou h = "." ou minuscule(h) = "(local)" ou minuscule(h) = "localhost"
    h = "127.0.0.1"
  finsi
  locale n = 1433
  si #p > 1
    n = nombre(rogner(p[2]))
    si n = nul ou n < 1 ou n > 65535
      erreur "port invalide : " + p[2]
    finsi
  finsi
retourner {hote = h, port = entier(n)}

procedure SV_DIALOGUE(ev)
  locale d = ui.fenetre{titre = "Connexion à un serveur SQL", largeur = 560, hauteur = 530, parent = fen, modale = vrai, sombre = REG.sombre}
  d.marge = 14
  d.espacement = 6
  CNXD = {fen = d}
  d:ajouter(ui.etiquette("serveur[.exe] (serveur SQL en Nim) ou SQL Server, en authentification SQL."))
  d:ajouter(ui.etiquette("Serveur (adresse,port)"))
  CNXD.srv = d:ajouter(ui.saisie{texte = sisinon(REG.sv_serveur = nul ou REG.sv_serveur = "", "127.0.0.1,1433", REG.sv_serveur)})
  d:ajouter(ui.etiquette("Compte"))
  CNXD.cpt = d:ajouter(ui.saisie{texte = sisinon(REG.sv_compte = nul ou REG.sv_compte = "", "sa", REG.sv_compte)})
  d:ajouter(ui.etiquette("Mot de passe (non enregistré)"))
  locale mdp = systeme.env("SQLNIM_MDP")
  CNXD.mdp = d:ajouter(ui.saisie{texte = sisinon(mdp = nul, "", mdp), motdepasse = vrai})
  d:ajouter(ui.etiquette("Base ouverte au départ"))
  CNXD.base = d:ajouter(ui.saisie{texte = sisinon(REG.sv_base = nul ou REG.sv_base = "", "master", REG.sv_base)})
  CNXD.tls = d:ajouter(ui.cases({"Connexion chiffrée (TDS 8, certificat reconnu par ce poste)"}))
  si REG.sv_tls = vrai
    CNXD.tls:cocher(1, vrai)
  finsi
  CNXD.msg = d:ajouter(ui.etiquette(""))
  CNXD.msg.couleur = "#F87171"
  locale r = d:ajouter(ui.rangee())
  locale bo = r:ajouter(ui.bouton("Se connecter", {defaut = vrai}))
  bo.surclic = @SV_DIALOGUE_OK
  locale ba = r:ajouter(ui.bouton("Annuler", {annuler = vrai}))
  ba.surclic = @SV_DIALOGUE_ANNULER
  CNXD.mdp:focus()
retourner

procedure SV_DIALOGUE_ANNULER(ev)
  CNXD.fen:fermer()
retourner

procedure SV_DIALOGUE_OK(ev)
  essayer
    locale a = SV_ADRESSE(CNXD.srv.valeur)
    locale c = {hote = a.hote, port = a.port, utilisateur = rogner(CNXD.cpt.valeur), motdepasse = CNXD.mdp.valeur, ;
                base = rogner(CNXD.base.valeur), tls = CNXD.tls:coche(1) = vrai}
    CNXD.msg.valeur = "Connexion…"
    SV_CONNECTER(c)
    REG.sv_serveur = a.hote + "," + a.port
    REG.sv_compte = c.utilisateur
    REG.sv_base = c.base
    REG.sv_tls = c.tls
    ECRIRE_REGLAGES()
    CNXD.fen:fermer()
  capturer e
    CNXD.msg.valeur = COURT(SV_MSG(e), 200)
  finessayer
retourner

fonction SV_MSG(e)
  && message sans le préfixe technique
  locale m = chaine(e)
  si contient(m, "certificate verify failed")
    m = "certificat du serveur non reconnu par ce poste. Décochez « connexion chiffrée », ou ajoutez son certificat aux certificats du système."
  finsi
  si contient(m, "Connection refused") ou contient(m, "refused")
    m = "aucun serveur ne répond à cette adresse et sur ce port."
  finsi
retourner m

fonction SV_FIL(base_)
  && ouvre une session : un fil et sa connexion
  si SV.code = nul
    SV.code = fichier.lire(fichier.joindre(systeme.dossierprogramme(), "fils", "session.lx"))
  finsi
  locale f = fil.demarrer(SV.code)
  f:envoyer({t = "connecter", hote = SV.cnx.hote, port = SV.cnx.port, utilisateur = SV.cnx.utilisateur, motdepasse = SV.cnx.motdepasse, ;
             base = base_, tls = SV.cnx.tls, appli = "SQL Studio"})
retourner f

procedure SV_CONNECTER(c)
  locale ancienne = SV.cnx
  SV.cnx = c
  locale f = nul
  locale m = nul
  essayer
    f = SV_FIL(c.base)
    m = SV_RECEVOIR(f, 15)
    si m = nul
      erreur "le serveur ne répond pas"
    finsi
    si m.k = "perdu"
      erreur m.msg
    finsi
  capturer e
    SV.cnx = ancienne
    erreur e
  finessayer
  && l'ancienne connexion et ses sessions se ferment
  SV_FERMER_SESSIONS()
  SV.ctl = f
  SV.ctlocc = faux
  SV.cnx.base = m.base
  SV.metabase = ""
  SV.nim = faux
  essayer
    SV_Q("set lock_timeout 8000", nul)
    locale r = SV_L("select serverproperty('moteur'), serverproperty('productversion'), serverproperty('servername')", nul)
    SV.nim = r[1][1] <> NUL0
    SV.version = r[1][2]
  capturer e
  finessayer
  SV.lcnx.valeur = c.utilisateur + " @ " + c.hote + "," + c.port + sisinon(SV.nim, " · serveur Nim", " · SQL Server") + sisinon(m.tls = "TLS", " · chiffrée", "")
  SV.bcnx.texte = "⛁ Changer…"
  EX_RACINE()
  SV_BASES()
  pour chaque d dans SV.docs
    d.base = SV.cnx.base
  suivant
  si #SV.docs = 0
    SV_NOUVEAU("", "", SV.cnx.base)
  finsi
  SV_META(SV.cnx.base)
  SV_RAFRAICHIR()
  SV_DIRE("Connecté à " + c.hote + "," + c.port)
retourner

fonction SV_RECEVOIR(f, delai)
  && attend un message du fil sans figer les fenêtres
  locale t0 = systeme.horloge()
  tantque vrai
    locale m = f:recevoir(0)
    si m <> nul
      retourner m
    finsi
    si systeme.horloge() - t0 > delai
      retourner nul
    finsi
    si non f:actif()
      m = f:recevoir(0)
      si m <> nul
        retourner m
      finsi
      retourner {k = "perdu", msg = "la session s'est arrêtée"}
    finsi
    systeme.attendre(0.004)
  fintantque
retourner nul

procedure SV_FERMER_SESSIONS()
  si SV.ctl <> nul
    SV_CLORE(SV.ctl)
    SV.ctl = nul
  finsi
  pour chaque d dans SV.docs
    SV_FERMER_SESSION(d)
  suivant
retourner

procedure SV_CLORE(f)
  essayer
    f:envoyer({t = "fermer"})
  capturer e
  finessayer
retourner

procedure SV_FERMER_SESSION(d)
  si d.fil <> nul
    SV_CLORE(d.fil)
    d.fil = nul
  finsi
  d.pret = faux
  d.cours = faux
  d.debug = faux
retourner

fonction SV_PRET()
  si SV.ctl = nul
    SV_DIRE("Connectez-vous d'abord : ⛁ Connecter…")
    retourner faux
  finsi
retourner vrai

&&
&& Session de service : requêtes courtes et synchrones
&&

fonction SV_Q(sql, base_)
  && liste des jeux de résultats {cols, l} ; la première erreur est levée ; une connexion tombée est rétablie une fois
  essayer
    retourner SV_Q1(sql, base_)
  capturer e
    si commencepar(chaine(e), "connexion perdue") et SV.ctl <> nul
      retourner SV_Q1(sql, base_)
    finsi
    erreur e
  finessayer
retourner nul

fonction SV_Q1(sql, base_)
  si SV.ctl = nul
    erreur "pas de connexion : ⛁ Connecter…"
  finsi
  locale t0 = systeme.horloge()
  tantque SV.ctlocc
    si systeme.horloge() - t0 > 12
      erreur "la session de service est occupée"
    finsi
    systeme.attendre(0.005)
  fintantque
  SV.ctlocc = vrai
  locale jeux = {}
  locale err = nul
  essayer
    si base_ <> nul et base_ <> ""
      sql = "use " + CR(base_) + " " + sql
    finsi
    SV.ctl:envoyer({t = "sql", sql = sql, max = 0})
    tantque vrai
      locale m = SV_RECEVOIR(SV.ctl, 60)
      si m = nul
        err = "pas de réponse du serveur"
        sortir
      finsi
      faire cas
      cas m.k = "colonnes"
        inserer(jeux, {cols = m.c, l = {}})
      cas m.k = "lignes"
        pour chaque x dans m.l
          inserer(jeux[#jeux].l, x)
        suivant
      cas m.k = "erreur"
        si err = nul
          err = m.msg
        finsi
      cas m.k = "fin"
        sortir
      cas m.k = "perdu"
        err = "connexion perdue : " + m.msg
        && une nouvelle session de service remplacera celle-ci
        locale b = nul
        pour chaque bb dans {SV.cnx.base, "master"}
          si b = nul ou b.k = "perdu"
            SV.ctl = SV_FIL(bb)
            b = SV_RECEVOIR(SV.ctl, 15)
          finsi
        suivant
        si b = nul ou b.k = "perdu"
          SV.ctl = nul
          SV.lcnx.valeur = "connexion perdue"
        finsi
        sortir
      fincas
    fintantque
  capturer e
    err = chaine(e)
  finessayer
  SV.ctlocc = faux
  si err <> nul
    erreur err
  finsi
retourner jeux

fonction SV_L(sql, base_)
  && lignes du dernier jeu de résultats
  locale j = SV_Q(sql, base_)
  si #j = 0
    retourner {}
  finsi
retourner j[#j].l

fonction CR(x)
retourner "[" + remplacertexte(x, "]", "]]") + "]"

fonction LT(x)
retourner "N'" + remplacertexte(x, "'", "''") + "'"

procedure SV_BASES()
  SV.cbase:vider()
  SV.bases = {}
  pour chaque r dans SV_L("select name from sys.databases order by case when name in ('master','tempdb','model','msdb') then 1 else 0 end, name", nul)
    inserer(SV.bases, r[1])
    SV.cbase:ajouter(r[1])
  suivant
retourner

procedure SV_MONTRER_BASE(d)
  && la base du script affiché dans la liste déroulante
  si d = nul ou SV.bases = nul
    retourner
  finsi
  pour i = 1 a #SV.bases
    si minuscule(SV.bases[i]) = minuscule(sisinon(d.base = nul, "", d.base))
      SV.cbase.valeur = chaine(i)
      retourner
    finsi
  suivant
retourner

procedure SV_BASE_CHOISIE(ev)
  locale d = SV_DOC()
  locale i = valeur(chaine(SV.cbase.valeur))
  si d = nul ou SV.bases = nul ou i < 1 ou i > #SV.bases ou SV.bases[i] = d.base
    retourner
  finsi
  si d.cours
    SV_DIRE("Une exécution est en cours dans ce script.")
    SV_MONTRER_BASE(d)
    retourner
  finsi
  d.base = SV.bases[i]
  si d.fil <> nul et d.pret
    && la session suit : ses tables temporaires et sa transaction restent
    d.file = {{sql = "use " + CR(d.base), ligne = 1, genre = "cache"}}
    SV_LANCER_SUITE(d)
  finsi
  SV_META(d.base)
retourner

&&
&& Scripts
&&

fonction SV_DOC()
  locale u = SV.ed:actif()
retourner SV_DOC_DE(u)

fonction SV_DOC_DE(u)
  pour chaque d dans SV.docs
    si d.uid = u
      retourner d
    finsi
  suivant
retourner nul

fonction SV_NOUVEAU(nom, texte_, base_)
  si nom = nul ou nom = ""
    SV.numero += 1
    nom = "Script " + SV.numero + ".sql"
  finsi
  locale u = SV.ed:nouveau(nom)
  SV.ed:langage("sql", u)
  si texte_ <> nul et texte_ <> ""
    SV.ed:fixertexte(texte_, u, vrai)
  finsi
retourner SV_AJOUTER_DOC(u, nom, base_)

fonction SV_AJOUTER_DOC(u, nom, base_)
  locale b = base_
  si b = nul ou b = ""
    b = sisinon(SV.cnx = nul, "master", SV.cnx.base)
  finsi
  locale d = {uid = u, nom = nom, base = b, fil = nul, pret = faux, spid = nul, cours = faux, file = {}, lot = nul, res = {}, cur = 0, ;
              msgs = {}, arbre = nul, conseils = nul, debug = faux, echec = faux, t0 = 0, duree = nul, conds = {}, module = nul, lect = faux}
  inserer(SV.docs, d)
  SV.ed:activer(u)
  SV_RAFRAICHIR()
  SV_MONTRER()
  SV.ed:focus()
retourner d

procedure SV_NOUVEAU_EV(ev)
  locale d = SV_DOC()
  SV_NOUVEAU("", "", sisinon(d = nul, nul, d.base))
retourner

procedure SV_OUVRIR_EV(ev)
  locale p = ui.ouvrirfichier{titre = "Ouvrir un script SQL", filtre = "SQL|*.sql|Tous|*"}
  si p <> nul
    SV_OUVRIR(p)
  finsi
retourner

procedure SV_OUVRIR(p)
  essayer
    locale u = SV.ed:ouvrir(p)
    si SV_DOC_DE(u) = nul
      SV.ed:langage("sql", u)
      SV_AJOUTER_DOC(u, fichier.nom(p), nul)
    finsi
  capturer e
    SV_DIRE("Ouverture impossible : " + e)
  finessayer
retourner

procedure SV_ENREGISTRER_EV(ev)
  SV_ENREGISTRER(faux)
retourner

procedure SV_ENREGISTRER(sous)
  locale d = SV_DOC()
  si d = nul
    retourner
  finsi
  locale p = SV.ed:chemin(d.uid)
  si sous ou p = nul ou p = "" ou non fichier.existe(p)
    p = ui.enregistrerfichier{titre = "Enregistrer le script", nom = sisinon(finitpar(minuscule(d.nom), ".sql") ou contient(d.nom, "."), d.nom, d.nom + ".sql"), filtre = "SQL|*.sql|Tous|*"}
    si p = nul
      retourner
    finsi
  finsi
  essayer
    SV.ed:enregistrer(p, d.uid)
    d.nom = fichier.nom(p)
    SV_DIRE("Enregistré : " + p)
  capturer e
    SV_DIRE("Enregistrement impossible : " + e)
  finessayer
retourner

procedure SV_FERMER_DOC(u)
  locale d = SV_DOC_DE(u)
  si d = nul
    SV.ed:fermer(u)
    retourner
  finsi
  si SV.ed:modifie(u) et rogner(SV.ed:texte(u)) <> "" et non d.lect
    si non ui.confirmer("Fermer « " + d.nom + " » sans enregistrer ses modifications ?")
      retourner
    finsi
  finsi
  si d.debug
    DG_ARRETER()
  finsi
  SV_FERMER_SESSION(d)
  locale garde = {}
  pour chaque x dans SV.docs
    si x <> d
      inserer(garde, x)
    finsi
  suivant
  SV.docs = garde
  SV.ed:fermer(u)
  SV_RAFRAICHIR()
retourner

procedure SV_TEXTE_CHANGE(ev)
  && les alias du script alimentent la saisie assistée (relus par SV_TIC après une pause de la frappe)
  SV.frappe = systeme.horloge()
retourner

procedure SV_SIGNAL(ev)
  locale s = sisinon(ev.texte = nul, "", ev.texte)
  si commencepar(s, "pos:")
    retourner
  finsi
  si commencepar(s, "bp:")
    DG_POINTS_CHANGES(valeur(souschaine(s, 4)))
    retourner
  finsi
  si commencepar(s, "doc:")
    SV_RAFRAICHIR()
    retourner
  finsi
  si non commencepar(s, "cmd:")
    retourner
  finsi
  s = souschaine(s, 5)
  si s = "goto"
    && F2 (outils) et Ctrl+G arrivent sous le même nom
    systeme.attendre(0.05)
    si SV.touche = "outils" et systeme.horloge() - SV.touchet < 0.3
      retourner
    finsi
  finsi
  si s = "debug"
    && l'éditeur envoie la même commande pour F5 et Alt+F5 : la touche de la fenêtre, qui suit, les distingue
    systeme.attendre(0.05)
    si (SV.touche = "deboguer" ou SV.touche = "debug") et systeme.horloge() - SV.touchet < 0.3
      retourner
    finsi
  finsi
  si non SV_UNE(sisinon(s = "run", "debug", s))
    retourner
  finsi
  faire cas
  cas s = "debug" ou s = "run"
    SV_F5()
  cas s = "stop"
    SV_ARRETER_EV(nul)
  cas s = "stepover"
    DG_CMD("pas")
  cas s = "stepinto"
    DG_CMD("entrer")
  cas s = "stepout"
    DG_CMD("sortir")
  cas s = "save"
    SV_ENREGISTRER(faux)
  cas s = "saveas"
    SV_ENREGISTRER(vrai)
  cas s = "new"
    SV_NOUVEAU_EV(nul)
  cas s = "open"
    SV_OUVRIR_EV(nul)
  cas s = "find"
    SV_RECHERCHER(faux)
  cas s = "replace"
    SV_RECHERCHER(vrai)
  cas s = "findnext"
    SV_SUIVANT_TROUVE(faux)
  cas s = "findprev"
    SV_SUIVANT_TROUVE(vrai)
  cas s = "goto"
    SV_ALLER_LIGNE()
  cas s = "closetab"
    SV_FERMER_DOC(SV.ed:actif())
  cas commencepar(s, "close:")
    SV_FERMER_DOC(valeur(souschaine(s, 7)))
  cas commencepar(s, "definition:")
    EX_DEFINITION(souschaine(s, 12))
  fincas
retourner

fonction SV_UNE(cle)
  && une touche peut arriver deux fois (commande de l'éditeur, puis touche de la fenêtre) : la seconde est ignorée
  locale t = systeme.horloge()
  si SV.touche = cle et t - SV.touchet < 0.12
    retourner faux
  finsi
  SV.touche = cle
  SV.touchet = t
retourner vrai

procedure SV_F5()
  && F5 : continuer si le débogueur est en pause, sinon exécuter
  si DG.doc <> nul et DG.doc.debug
    DG_CMD("continuer")
  sinon
    SV_EXECUTER(faux)
  finsi
retourner

fonction SV_TOUCHE(t, m)
  && touches de la fenêtre quand l'onglet Serveur est affiché ; vrai si la touche est prise
  locale f = {f1 = 1073741882, f2 = 1073741883, f5 = 1073741886, f7 = 1073741888, f9 = 1073741890, f10 = 1073741891, f11 = 1073741892, f12 = 1073741893}
  && mêmes noms que les commandes de l'éditeur, pour reconnaître une touche déjà servie
  locale nom = ""
  faire cas
  cas t = f.f5 et m.alt
    nom = "deboguer"
  cas t = f.f5 et m.maj
    nom = "stop"
  cas t = f.f5 ou (m.cmd et t = 101)
    nom = "debug"
  cas t = f.f2
    nom = "outils"
  cas t = f.f10
    nom = "stepover"
  cas t = f.f11
    nom = sisinon(m.maj, "stepout", "stepinto")
  cas m.cmd et t = 115
    nom = "save"
  cas m.cmd et t = 110
    nom = "new"
  cas m.cmd et t = 111
    nom = "open"
  cas m.cmd et t = 119
    nom = "closetab"
  fincas
  si nom <> "" et non SV_UNE(nom)
    retourner vrai
  finsi
  faire cas
  cas t = f.f5 et m.alt
    DG_DEMARRER_EV(nul)
  cas t = f.f5 et m.maj
    SV_ARRETER_EV(nul)
  cas t = f.f5
    SV_F5()
  cas t = f.f7
    SV_MESURER_EV(nul)
  cas t = f.f2
    EX_OUTILS_EV(nul)
  cas t = f.f12
    EX_DEFINITION(SV.ed:motcourant())
  cas t = f.f9 et m.maj
    DG_CONDITION_EV(nul)
  cas t = f.f10
    DG_CMD("pas")
  cas t = f.f11
    DG_CMD(sisinon(m.maj, "sortir", "entrer"))
  cas m.cmd et t = 101
    SV_F5()
  cas m.cmd et t = 107
    SV.ed:commande("commenter")
  cas m.cmd et t = 103
    SV_ALLER_LIGNE()
  cas m.cmd et t = 115
    SV_ENREGISTRER(faux)
  cas m.cmd et t = 119
    SV_FERMER_DOC(SV.ed:actif())
  cas m.cmd et t = 110
    SV_NOUVEAU_EV(nul)
  cas m.cmd et t = 111
    SV_OUVRIR_EV(nul)
  cas m.alt et t >= 49 et t <= 53
    SV.bas.valeur = t - 48
  cas m.alt et t = 112
    DG_CMD("pause")
  cas m.alt et t = 101
    DG_EVALUER_EV(nul)
  cas m.alt et t = 119
    DG_ESPION_EV(nul)
  cas m.alt et t = 110
    DG_CMD("pas")
  cas m.alt et t = 105
    DG_CMD("entrer")
  cas m.alt et t = 111
    DG_CMD("sortir")
  autrement
    retourner faux
  fincas
retourner vrai

procedure SV_ALLER_LIGNE()
  locale n = ui.demander("Aller à la ligne", "")
  si n <> nul et nombre(n) <> nul
    SV.ed:aller(entier(nombre(n)), 1)
    SV.ed:focus()
  finsi
retourner

procedure SV_RECHERCHER(remplacer)
  locale o = SV.recherche
  locale sel = SV.ed:selection()
  si sel <> nul et sel <> "" et non contient(sel, car(10))
    o.texte = sel
  finsi
  locale r = ui.rechercher{texte = o.texte, remplacement = o.remplacement, remplacer = remplacer, casse = o.casse, motentier = o.motentier}
  si r = nul
    retourner
  finsi
  SV.recherche = r
  faire cas
  cas r.action = "toutremplacer"
    SV_DIRE(SV.ed:remplacertout(r.texte, r.remplacement, r) + " remplacement(s)")
  cas r.action = "remplacer"
    SV.ed:remplacer(r.texte, r.remplacement, r)
  autrement
    si non SV.ed:chercher(r.texte, r)
      SV_DIRE("« " + r.texte + " » introuvable")
    finsi
  fincas
  SV.ed:focus()
retourner

procedure SV_SUIVANT_TROUVE(arriere)
  si SV.recherche.texte = ""
    SV_RECHERCHER(faux)
    retourner
  finsi
  locale o = copier(SV.recherche)
  o.arriere = arriere
  si non SV.ed:chercher(o.texte, o)
    SV_DIRE("« " + o.texte + " » introuvable")
  finsi
retourner

procedure SV_MONTRER()
  && l'onglet Serveur au premier plan
  si VUE_ACTIVE() <> 5
    W.vues.valeur = 5
  finsi
  PANNEAU_SELON_VUE(5)
retourner

procedure SV_DIRE(m)
  si SV.etat <> nul
    SV.etat.valeur = COURT(remplacertexte(chaine(m), car(10), " "), 160)
  finsi
  STATUT(remplacertexte(chaine(m), car(10), " "))
retourner

&&
&& Lots : GO seul sur sa ligne, hors des commentaires et des chaînes
&&

fonction SV_EST_GO(l)
  locale t = rogner(decouper(l + "--", "--")[1])
  locale u = minuscule(t)
  si u = "go" ou u = "go;"
    retourner 1
  finsi
  si commencepar(u, "go ")
    locale n = nombre(rogner(souschaine(u, 4)))
    si n <> nul et n >= 0 et n < 10000
      retourner entier(n)
    finsi
  finsi
retourner nul

fonction SV_LOTS(texte_, decalage)
  && liste de {sql, ligne (1re ligne dans l'éditeur), lignes}
  locale r = {}
  locale ls = decouper(remplacertexte(texte_, car(13), ""), car(10))
  locale b = {}
  locale deb = 1
  locale plein = faux
  locale etat = ""
  pour y = 1 a #ls
    locale l = ls[y]
    locale n = nul
    si etat = ""
      n = SV_EST_GO(l)
    finsi
    si n <> nul
      si plein
        pour k = 1 a n
          inserer(r, {sql = joindre(b, car(10)), ligne = deb + decalage, lignes = #b})
        suivant
      finsi
      b = {}
      deb = y + 1
      plein = faux
    sinon
      inserer(b, l)
      si rogner(l) <> ""
        plein = vrai
      finsi
      etat = SV_ETAT_LIGNE(l, etat)
    finsi
  suivant
  si plein
    inserer(r, {sql = joindre(b, car(10)), ligne = deb + decalage, lignes = #b})
  finsi
retourner r

fonction SV_ETAT_LIGNE(l, etat)
  && état à la fin d'une ligne : "" normal, "'" chaîne, "*" commentaire, "]" ou guillemet : nom
  si etat = "" et non contient(l, "'") et non contient(l, "/*") et non contient(l, "[") et non contient(l, car(34))
    retourner ""
  finsi
  locale c = caracteres(l)
  locale i = 1
  tantque i <= #c
    locale x = c[i]
    locale y = sisinon(i < #c, c[i + 1], "")
    faire cas
    cas etat = "*"
      si x = "*" et y = "/"
        etat = ""
        i += 1
      finsi
    cas etat <> ""
      si x = etat
        etat = ""
      finsi
    cas x = "-" et y = "-"
      retourner ""
    cas x = "/" et y = "*"
      etat = "*"
      i += 1
    cas x = "'" ou x = car(34)
      etat = x
    cas x = "["
      etat = "]"
    fincas
    i += 1
  fintantque
retourner etat

fonction SV_MODULE_DE(sql)
  && en-tête CREATE / ALTER d'un module : {nom = « schéma.nom » en minuscules, ligne, oualter, verbe} ; nul sinon
  locale j = {}
  pour chaque x dans BL_JETONS(gauche(sql, 4000))
    si x.k <> "C"
      inserer(j, x)
      si #j >= 10
        sortir
      finsi
    finsi
  suivant
  si #j < 3 ou (j[1].u <> "CREATE" et j[1].u <> "ALTER")
    retourner nul
  finsi
  locale i = 2
  locale oa = faux
  si j[2].u = "OR" et j[3].u = "ALTER"
    oa = vrai
    i = 4
  finsi
  si j[i] = nul ou j[i + 1] = nul ou non ("|" + j[i].u + "|" $ "|PROC|PROCEDURE|FUNCTION|TRIGGER|VIEW|")
    retourner nul
  finsi
  locale a = SV_SANS_CROCHETS(j[i + 1].o)
  si j[i + 2] <> nul et j[i + 2].o = "." et j[i + 3] <> nul
    a = a + "." + SV_SANS_CROCHETS(j[i + 3].o)
  sinon
    a = "dbo." + a
  finsi
retourner {nom = minuscule(a), ligne = j[1].l, oualter = oa, verbe = j[1].u}

fonction SV_SANS_CROCHETS(x)
  si commencepar(x, "[") ou commencepar(x, car(34))
    retourner souschaine(x, 2, #x - 2)
  finsi
retourner x

&&
&& Exécution
&&

procedure SV_EXECUTER_EV(ev)
  SV_EXECUTER(faux)
retourner

procedure SV_MESURER_EV(ev)
  SV.mesure = non SV.mesure
  SV.bmes.couleur = sisinon(SV.mesure, sisinon(REG.sombre, "#FBBF24", "#B45309"), TH().texte)
  SV_DIRE(sisinon(SV.mesure, "Mesure active : arbre des volumes et conseils à la prochaine exécution.", "Mesure coupée."))
retourner

procedure SV_EXECUTER(deboguer)
  locale d = SV_DOC()
  si d = nul ou non SV_PRET()
    si d = nul et SV.ctl <> nul
      SV_NOUVEAU("", "", nul)
    finsi
    retourner
  finsi
  si d.cours
    SV_DIRE("Une exécution est déjà en cours dans ce script (Maj+F5 pour l'annuler).")
    retourner
  finsi
  si d.lect
    SV_DIRE("Source affichée par le débogueur : lancez l'exécution depuis votre script.")
    retourner
  finsi
  locale sel = SV.ed:selection()
  locale lots = nul
  si non deboguer et sel <> nul et rogner(sel) <> ""
    && ligne où commence la sélection : le curseur est à l'un de ses deux bouts
    locale cur = SV.ed:curseur()
    locale t = SV.ed:texte(d.uid)
    locale nl = #decouper(sel, car(10)) - 1
    locale deb = cur.ligne
    si nl > 0
      locale ls = decouper(t, car(10))
      locale prem = decouper(sel, car(10))[1]
      si cur.ligne - nl >= 1 et finitpar(remplacertexte(ls[cur.ligne - nl], car(13), ""), remplacertexte(prem, car(13), ""))
        deb = cur.ligne - nl
      finsi
    finsi
    lots = SV_LOTS(sel, deb - 1)
  sinon
    lots = SV_LOTS(SV.ed:texte(d.uid), 0)
  finsi
  si #lots = 0
    SV_DIRE("Rien à exécuter.")
    retourner
  finsi
  d.res = {}
  d.cur = 0
  d.msgs = {}
  d.arbre = nul
  d.conseils = nul
  d.echec = faux
  d.duree = nul
  d.file = lots
  d.debug = deboguer
  d.t0 = systeme.horloge()
  SV.ed:diagnostics({}, d.uid)
  si non deboguer et SV.mesure
    locale k = sisinon(SV.nim, "TREE", "PROFILE")
    && les conseils portent sur le dernier lot exécuté : ils sont demandés après chacun
    locale f = {{sql = "SET STATISTICS " + k + " ON", ligne = 1, genre = "cache"}}
    pour chaque b dans lots
      inserer(f, b)
      si SV.nim
        inserer(f, {sql = "EXEC sp_atlas_conseils", ligne = 1, genre = "conseils"})
      finsi
    suivant
    inserer(f, {sql = "SET STATISTICS " + k + " OFF", ligne = 1, genre = "cache"})
    d.file = f
  finsi
  d.cours = vrai
  SV_RAFRAICHIR()
  si d.fil = nul
    d.pret = faux
    d.fil = SV_FIL(d.base)      && la suite part quand la session dit bonjour (SV_TIC)
  sinon
    SV_DEPART(d)
  finsi
  SV_DIRE("Exécution…")
retourner

procedure SV_DEPART(d)
  si d.debug
    essayer
      DG_ATTACHER(d)
    capturer e
      d.cours = faux
      d.debug = faux
      SV_DIRE("Débogage impossible : " + e)
      SV_RAFRAICHIR()
      retourner
    finessayer
  finsi
  SV_LANCER_SUITE(d)
retourner

procedure SV_LANCER_SUITE(d)
  si #d.file = 0
    SV_TERMINE(d)
    retourner
  finsi
  d.lot = d.file[1]
  retirer(d.file, 1)
  d.courant = nul
  d.cours = vrai
  si d.debug et d.lot.genre = nul
    essayer
      DG_POSER_POINTS(d, d.lot, faux)
    capturer e
      SV_DIRE("Points d'arrêt : " + e)
    finessayer
  finsi
  d.fil:envoyer({t = "sql", sql = d.lot.sql, max = SV_MAX().garde})
retourner

procedure SV_TERMINE(d)
  locale etait_debug = d.debug
  locale mesurait = d.lot <> nul et d.lot.genre = "cache" et #d.res = 0 et #d.msgs = 0
  d.cours = faux
  d.duree = systeme.horloge() - d.t0
  si etait_debug
    DG_FIN(d)
  finsi
  si SV_DOC() = d
    si non mesurait
      SV_DIRE(sisinon(d.echec, "Terminé avec des erreurs", "Terminé") + " en " + arrondi(d.duree, 3) + " s — " + #d.res + " résultat(s)")
      si etait_debug ou #d.res = 0 ou d.echec
        si non (etait_debug et #d.res > 0)
          SV.bas.valeur = 2
        sinon
          SV.bas.valeur = 1
        finsi
      finsi
    finsi
    SV_RAFRAICHIR()
  finsi
retourner

procedure SV_ARRETER_EV(ev)
  locale d = SV_DOC()
  si DG.doc <> nul et DG.doc.debug
    DG_ARRETER()
    retourner
  finsi
  si d = nul ou non d.cours
    SV_DIRE("Aucune exécution en cours dans ce script.")
    retourner
  finsi
  d.file = {}
  d.fil:envoyer({t = "annuler"})
  SV_DIRE("Annulation demandée…")
retourner

&&
&& Relève des messages des fils
&&

procedure SV_TIC(ev)
  si SV.entic
    retourner
  finsi
  SV.entic = vrai
  essayer
    pour chaque d dans copier(SV.docs)
      si d.fil <> nul et (d.cours ou non d.pret)
        SV_RELEVER(d)
      finsi
    suivant
    si DG.doc <> nul et DG.doc.debug et non DG.pause et non SV.ctlocc
      DG_SONDER(0)
    finsi
    si SV.frappe <> nul et systeme.horloge() - SV.frappe > 0.6
      SV.frappe = nul
      SV_NOMS()
    finsi
  capturer e
    SV_DIRE("Serveur : " + e)
  finessayer
  SV.entic = faux
retourner

procedure SV_RELEVER(d)
  && au début d'une exécution, une courte attente enchaîne les petits lots sans attendre le tic suivant
  locale att = sisinon(systeme.horloge() - d.t0 < 0.5, 0.008, 0)
  pour k = 1 a 200
    locale m = d.fil:recevoir(att)
    si m = nul
      si non d.fil:actif()
        m = {k = "perdu", msg = "la session s'est arrêtée"}
      sinon
        retourner
      finsi
    finsi
    SV_MESSAGE(d, m)
    si d.fil = nul ou (non d.cours et d.pret)
      retourner
    finsi
  suivant
retourner

procedure SV_MESSAGE(d, m)
  locale cache = d.lot <> nul et d.lot.genre <> nul
  faire cas
  cas m.k = "bonjour"
    d.pret = vrai
    d.spid = m.spid
    d.base = m.base
    si d.cours
      SV_DEPART(d)
    finsi
  cas m.k = "colonnes"
    locale g = {cols = m.c, l = {}, total = 0}
    si #m.c > 3 et m.c[1].nom = "Noeud" et m.c[4].nom = "Arbre"
      && un arbre par lot : ils s'ajoutent
      si d.arbre = nul
        d.arbre = g
      sinon
        g = d.arbre
      finsi
      g.service = vrai
    sinonsi cache et d.lot.genre = "conseils"
      si d.conseils = nul
        d.conseils = g
      sinon
        g = d.conseils
      finsi
    sinonsi cache
      && résultat d'un ordre de service : ignoré
    sinon
      inserer(d.res, g)
      si #d.res = 1
        d.cur = 1
        si SV_DOC() = d et non d.debug
          SV.bas.valeur = 1
        finsi
      finsi
    finsi
    d.courant = g
  cas m.k = "lignes"
    locale g = d.courant
    si g <> nul
      locale avant = #g.l
      pour chaque x dans m.l
        inserer(g.l, x)
      suivant
      g.total += #m.l
      && les premières lignes s'affichent sans attendre la fin
      si avant = 0 et SV_DOC() = d et d.res[d.cur] = g
        SV_MONTRER_RESULTAT(d)
      finsi
    finsi
  cas m.k = "fait"
    si d.courant <> nul et m.recues > 0
      d.courant.total = m.recues
    finsi
    si non cache et non d.debug et (d.courant = nul ou d.courant.service <> vrai)
      SV_MSG_AJOUTER(d, m.n + " ligne(s) concernée(s)", faux, nul, nul)
    finsi
    d.courant = nul
  cas m.k = "erreur"
    si non cache
      d.echec = vrai
      locale l = nul
      si m.proc = nul ou m.proc = ""
        l = d.lot.ligne + m.ligne - 1
      finsi
      SV_MSG_AJOUTER(d, "Msg " + m.num + ", niveau " + m.niv + sisinon(l = nul, ", procédure " + m.proc + ", ligne " + m.ligne, ", ligne " + l) + " : " + m.msg, vrai, l, m.proc)
      si l <> nul et SV_DOC() = d
        locale ls = decouper(SV.ed:texte(d.uid), car(10))
        si l >= 1 et l <= #ls
          SV.ed:diagnostics({{ligne = l, colonne = 1, longueur = max(1, longueur(ls[l])), genre = "erreur", message = m.msg}}, d.uid)
        finsi
      finsi
    finsi
  cas m.k = "info"
    si non cache et m.num <> 5701 et m.num <> 5703
      SV_MSG_AJOUTER(d, m.msg, faux, nul, nul)
    finsi
  cas m.k = "base"
    d.base = m.base
  cas m.k = "fin"
    si d.cours
      SV_LANCER_SUITE(d)
    finsi
  cas m.k = "perdu"
    d.fil = nul
    d.pret = faux
    d.file = {}
    d.echec = vrai
    si d.debug
      DG_FIN(d)
    finsi
    d.cours = faux
    SV_MSG_AJOUTER(d, "Connexion perdue : " + SV_MSG(m.msg), vrai, nul, nul)
    SV.bas.valeur = 2
    SV_DIRE("Connexion perdue : " + SV_MSG(m.msg))
    SV_RAFRAICHIR()
  fincas
retourner

procedure SV_MSG_AJOUTER(d, t, err, ligne_, proc_)
  pour chaque x dans decouper(remplacertexte(t, car(13), ""), car(10))
    inserer(d.msgs, {t = x, err = err, ligne = ligne_, proc = proc_})
  suivant
retourner

&&
&& Affichage du volet
&&

procedure SV_RAFRAICHIR()
  && tout le volet suit le script affiché
  locale d = SV_DOC()
  SV_MONTRER_BASE(d)
  SV_MONTRER_RESULTAT(d)
  SV_MONTRER_MESSAGES(d)
  SV_MONTRER_ARBRE(d)
  SV_MONTRER_CONSEILS(d)
retourner

procedure SV_VOLET_CHANGE(ev)
retourner

fonction SV_VUE(v)
  && une cellule dans une grille : NULL lisible, une seule ligne, longueur bornée
  si v = NUL0
    retourner "NULL"
  finsi
  si longueur(v) > 300
    v = gauche(v, 300) + "…"
  finsi
  si contient(v, car(10))
    v = remplacertexte(remplacertexte(v, car(13), ""), car(10), " ⏎ ")
  finsi
retourner v

fonction SV_GRILLE(zone, r, maxi)
  && grille neuve pour un jeu de résultats : largeurs d'après les premières lignes, NULL en gris
  locale g = zone:ajouter(ui.grille())
  g.ancrage = "centre"
  locale n = min(#r.l, maxi)
  locale rows = {}
  pour i = 1 a n
    locale x = {}
    pour chaque v dans r.l[i]
      inserer(x, sisinon(longueur(v) < 60 et v <> NUL0 et non contient(v, car(10)), v, SV_VUE(v)))
    suivant
    inserer(rows, x)
  suivant
  pour j = 1 a #r.cols
    locale c = r.cols[j]
    locale titre = sisinon(c.nom = "", "(sans nom)", c.nom)
    locale w = longueur(titre) + longueur(c.type) + 2
    pour i = 1 a min(n, 200)
      w = max(w, longueur(rows[i][j]))
    suivant
    g:ajoutercolonne{nom = "c" + j, titre = titre + "  " + c.type, largeur = BORNE(w * 8 + 18, 70, 480)}
    g:ajouterformat("c" + j, "=", "NULL", {texte = "#7C8694"})
  suivant
  g:remplacerlignes(rows)
retourner g

procedure SV_MONTRER_RESULTAT(d)
  si SV.gres <> nul
    SV.gres:detruire()
    SV.gres = nul
  finsi
  SV.choix = nul
  si d = nul ou #d.res = 0
    SV.lres.valeur = sisinon(d <> nul et d.cours, "Exécution en cours…", "Aucun résultat")
    retourner
  finsi
  locale r = d.res[d.cur]
  locale lim = SV_MAX()
  locale g = SV_GRILLE(SV.zres, r, lim.grille)
  g.surselection = @SV_CELLULE_CHOISIE
  g.surdoubleclic = @SV_CELLULE_EV
  SV.gres = g
  locale t = "Résultat " + d.cur + " / " + #d.res + " · " + r.total + " ligne(s)"
  si r.total > #r.l
    t += " (" + #r.l + " gardées, " + min(#r.l, lim.grille) + " affichées)"
  sinonsi #r.l > lim.grille
    t += " (" + lim.grille + " affichées, toutes exportées)"
  finsi
  si d.duree <> nul
    t += " · " + arrondi(d.duree, 3) + " s"
  finsi
  SV.lres.valeur = t
retourner

procedure SV_PRECEDENT(ev)
  locale d = SV_DOC()
  si d <> nul et d.cur > 1
    d.cur -= 1
    SV_MONTRER_RESULTAT(d)
  finsi
retourner

procedure SV_SUIVANT(ev)
  locale d = SV_DOC()
  si d <> nul et d.cur < #d.res
    d.cur += 1
    SV_MONTRER_RESULTAT(d)
  finsi
retourner

procedure SV_CELLULE_CHOISIE(ev)
  SV.choix = {ligne = ev.index, colonne = ev.colonne}
retourner

fonction SV_CELLULE()
  && cellule choisie : {titre, v} ou nul
  locale d = SV_DOC()
  si d = nul ou #d.res = 0 ou SV.choix = nul
    retourner nul
  finsi
  locale r = d.res[d.cur]
  locale x = r.l[SV.choix.ligne]
  locale c = r.cols[SV.choix.colonne]
  si x = nul ou c = nul
    retourner nul
  finsi
retourner {titre = c.nom + " (" + c.type + ")", v = x[SV.choix.colonne]}

procedure SV_CELLULE_EV(ev)
  si ev <> nul et ev.genre = "doubleclic" et ev.index <> nul et ev.index > 0
    SV.choix = {ligne = ev.index, colonne = ev.colonne}
  finsi
  locale c = SV_CELLULE()
  si c = nul
    SV_DIRE("Choisissez d'abord une cellule.")
    retourner
  finsi
  SV_TEXTE_FENETRE(c.titre, sisinon(c.v = NUL0, "NULL", SV_AERE(c.v)))
retourner

procedure SV_TEXTE_FENETRE(titre, t)
  locale f = ui.fenetre{titre = titre, largeur = 820, hauteur = 520, parent = fen, sombre = REG.sombre, disposition = "bordure"}
  locale e = f:ajouter(ui.saisie{texte = t, multiligne = vrai})
  e.ancrage = "centre"
retourner

fonction SV_AERE(x)
  && document XML d'une seule ligne : mis en retrait pour la lecture
  si non commencepar(x, "<") ou contient(x, car(10)) ou non contient(x, "><")
    retourner x
  finsi
  locale r = {}
  locale p = 0
  pour chaque m dans decouper(remplacertexte(x, "><", ">" + car(10) + "<"), car(10))
    si commencepar(m, "</")
      p = max(0, p - 1)
    finsi
    inserer(r, repliquer("  ", p) + m)
    si commencepar(m, "<") et non commencepar(m, "</") et non commencepar(m, "<?") et non commencepar(m, "<!") et non contient(m, "</") et non finitpar(m, "/>")
      p += 1
    finsi
  suivant
retourner joindre(r, car(10))

procedure SV_COPIER_EV(ev)
  locale c = SV_CELLULE()
  si c <> nul
    ui.pressepapiers(sisinon(c.v = NUL0, "", c.v))
    SV_DIRE("Cellule copiée.")
  finsi
retourner

procedure SV_COPIER_TOUT_EV(ev)
  locale d = SV_DOC()
  si d <> nul et #d.res > 0
    ui.pressepapiers(SV_TEXTE_EXPORT(d.res[d.cur], "tsv"))
    SV_DIRE(#d.res[d.cur].l + " ligne(s) copiées : collez-les dans un tableur.")
  finsi
retourner

procedure SV_EXPORTER_EV(ev)
  locale d = SV_DOC()
  si d = nul ou #d.res = 0
    SV_DIRE("Aucun résultat à exporter.")
    retourner
  finsi
  locale p = ui.enregistrerfichier{titre = "Exporter : l'extension choisit le format", nom = "resultat.csv", filtre = "CSV|*.csv|Tabulations|*.tsv|JSON|*.json"}
  si p <> nul
    SV_EXPORTER(d.res[d.cur], p)
  finsi
retourner

procedure SV_EXPORTER(r, p)
  essayer
    locale x = minuscule(fichier.extension(p))
    fichier.ecrire(p, SV_TEXTE_EXPORT(r, sisinon(finitpar(x, "json"), "json", sisinon(finitpar(x, "tsv"), "tsv", "csv"))))
    SV_DIRE(#r.l + " ligne(s) écrites dans " + p + sisinon(r.total > #r.l, " (sur " + r.total + ")", ""))
  capturer e
    SV_DIRE("Export impossible : " + e)
  finessayer
retourner

fonction SV_TEXTE_EXPORT(r, format_)
  && csv : point-virgule, UTF-8 avec marque ; tsv : tabulation ; json : tableau d'objets
  locale o = {}
  si format_ = "json"
    locale noms = {}
    pour chaque c dans r.cols
      inserer(noms, json(c.nom))
    suivant
    pour chaque l dans r.l
      locale x = {}
      pour j = 1 a #l
        locale v = l[j]
        inserer(x, noms[j] + ": " + sisinon(v = NUL0, "null", sisinon(r.cols[j].num, v, json(v))))
      suivant
      inserer(o, " {" + joindre(x, ", ") + "}")
    suivant
    retourner "[" + car(10) + joindre(o, "," + car(10)) + car(10) + "]" + car(10)
  finsi
  locale s = sisinon(format_ = "tsv", car(9), ";")
  locale t = {}
  pour chaque c dans r.cols
    inserer(t, SV_CHAMP(c.nom, s))
  suivant
  inserer(o, joindre(t, s))
  pour chaque l dans r.l
    locale x = {}
    pour chaque v dans l
      inserer(x, sisinon(v = NUL0, "", SV_CHAMP(v, s)))
    suivant
    inserer(o, joindre(x, s))
  suivant
retourner sisinon(format_ = "csv", car(65279), "") + joindre(o, car(10)) + car(10)

fonction SV_CHAMP(v, s)
  si contient(v, s) ou contient(v, car(34)) ou contient(v, car(10))
    retourner car(34) + remplacertexte(v, car(34), car(34) + car(34)) + car(34)
  finsi
retourner v

&& messages
procedure SV_MONTRER_MESSAGES(d)
  locale l = {}
  si d <> nul
    pour chaque m dans d.msgs
      inserer(l, {sisinon(m.err, "✖", ""), sisinon(m.ligne = nul, "", chaine(m.ligne)), m.t})
    suivant
  finsi
  SV.gmsg:remplacerlignes(l)
retourner

procedure SV_MESSAGE_DOUBLE(ev)
  locale d = SV_DOC()
  si d = nul ou ev.index = nul ou d.msgs[ev.index] = nul
    retourner
  finsi
  locale m = d.msgs[ev.index]
  si m.ligne <> nul
    SV.ed:aller(m.ligne, 1, d.uid)
    SV.ed:focus()
  sinonsi m.proc <> nul et m.proc <> ""
    EX_DEFINITION(m.proc)
  finsi
retourner

&& arbre des volumes
procedure SV_MONTRER_ARBRE(d)
  locale rows = {}
  SV.rarb = nul
  si d <> nul et d.arbre <> nul
    locale r = d.arbre
    SV.rarb = r
    locale ix = {}
    pour j = 1 a #r.cols
      ix[r.cols[j].nom] = j
    suivant
    SV.ixarb = ix
    locale tot = 0.0001
    pour chaque l dans r.l
      tot = max(tot, valeur(sisinon(ix["DureePropreMs"] = nul, "0", l[ix["DureePropreMs"]])))
    suivant
    pour chaque l dans r.l
      locale x = {}
      locale part = 100 * valeur(sisinon(ix["DureePropreMs"] = nul, "0", l[ix["DureePropreMs"]])) / tot
      pour chaque c dans SV_COLONNES_ARBRE()
        si c[5] = ""
          inserer(x, sisinon(c[1] = "part", entier(part), repliquer("█", entier(part / 10 + 0.5))))
        sinon
          locale v = sisinon(ix[c[5]] = nul, "", l[ix[c[5]]])
          si c[1] = "op"
            v = remplacertexte(remplacertexte(v, "|-- ", "└ "), "  ", "    ")
          finsi
          inserer(x, sisinon(v = NUL0, "", v))
        finsi
      suivant
      inserer(rows, x)
    suivant
    SV.ldet.valeur = "Choisissez une étape : son détail et l'origine de ses lignes s'affichent ici. Double-clic : tout le détail."
  sinon
    SV.ldet.valeur = "Activez ◷ Mesurer (F7), puis exécutez : les volumes de chaque étape s'affichent ici."
  finsi
  SV.garb:remplacerlignes(rows)
retourner

fonction SV_ARBRE_VAL(i, nom)
  locale l = SV.rarb.l[i]
  si l = nul ou SV.ixarb[nom] = nul
    retourner ""
  finsi
  locale v = l[SV.ixarb[nom]]
retourner sisinon(v = NUL0, "", v)

procedure SV_ARBRE_CHOIX(ev)
  si SV.rarb = nul ou ev.index = nul ou ev.index < 1
    retourner
  finsi
  SV.noeud = ev.index
  locale t = SV_ARBRE_VAL(ev.index, "Detail")
  locale p = SV_ARBRE_VAL(ev.index, "Provenance")
  SV.ldet.valeur = COURT(remplacertexte(t, car(10), " ") + sisinon(p = "", "", "   ← " + p), 260)
retourner

procedure SV_ARBRE_DOUBLE(ev)
  locale i = sisinon(ev.index = nul ou ev.index < 1, SV.noeud, ev.index)
  si SV.rarb = nul ou i = nul
    retourner
  finsi
  locale o = {}
  pour chaque c dans SV.rarb.cols
    locale v = SV_ARBRE_VAL(i, c.nom)
    si v <> ""
      inserer(o, c.nom + " : " + v)
    finsi
  suivant
  SV_TEXTE_FENETRE("Étape " + i, joindre(o, car(10)))
retourner

&& conseils
fonction SV_CONSEIL_VAL(i, nom)
  locale r = SV_DOC().conseils
  pour j = 1 a #r.cols
    si r.cols[j].nom = nom
      locale v = r.l[i][j]
      retourner sisinon(v = NUL0, "", v)
    finsi
  suivant
retourner ""

procedure SV_MONTRER_CONSEILS(d)
  locale rows = {}
  SV.conseil = nul
  si d <> nul et d.conseils <> nul
    pour i = 1 a #d.conseils.l
      inserer(rows, {SV_CONSEIL_VAL(i, "Priorite"), SV_CONSEIL_VAL(i, "Type"), SV_CONSEIL_VAL(i, "Objet"), COURT(SV_CONSEIL_VAL(i, "Constat"), 200)})
    suivant
    SV.mcon.valeur = sisinon(#rows = 0, "Aucun conseil : rien à améliorer dans cette exécution.", "Choisissez un conseil.")
  sinon
    SV.mcon.valeur = "Les conseils suivent une exécution mesurée (F7)."
  finsi
  SV.gcon:remplacerlignes(rows)
retourner

procedure SV_CONSEIL_CHOIX(ev)
  locale d = SV_DOC()
  si d = nul ou d.conseils = nul ou ev.index = nul ou d.conseils.l[ev.index] = nul
    retourner
  finsi
  locale i = ev.index
  SV.conseil = i
  locale s = SV_CONSEIL_VAL(i, "Script")
  locale L = {"### " + SV_CONSEIL_VAL(i, "Type") + sisinon(SV_CONSEIL_VAL(i, "Objet") = "", "", " — " + SV_CONSEIL_VAL(i, "Objet")), "", ;
              "**Constat.** " + SV_CONSEIL_VAL(i, "Constat"), "", "**Conseil.** " + SV_CONSEIL_VAL(i, "Conseil"), "", ;
              SV_CONSEIL_VAL(i, "LignesLues") + " lignes lues · " + SV_CONSEIL_VAL(i, "DureeMs") + " ms · " + SV_CONSEIL_VAL(i, "PartDuree") + " % de la durée"}
  si s <> ""
    inserer(L, "")
    inserer(L, "```sql")
    inserer(L, s)
    inserer(L, "```")
  finsi
  SV.mcon.valeur = joindre(L, car(10))
retourner

procedure SV_CONSEIL_SCRIPT(ev)
  si SV.conseil = nul
    SV_DIRE("Choisissez un conseil.")
    retourner
  finsi
  locale s = SV_CONSEIL_VAL(SV.conseil, "Script")
  si s = ""
    SV_DIRE("Ce conseil n'a pas de script.")
    retourner
  finsi
  SV_NOUVEAU("conseil.sql", s, SV_DOC().base)
retourner

&&
&& Saisie assistée : objets et colonnes de la base, alias du script
&&

procedure SV_META(base_)
  si SV.metabase = base_ et SV.meta <> nul
    SV_NOMS()
    retourner
  finsi
  locale m = {objs = {}, cols = {}}
  essayer
    locale j = SV_Q("select schema_name(schema_id), name, type from sys.objects where type in ('U','V','P','FN','IF','TF') order by 2; " + ;
                    "select schema_name(o.schema_id), o.name, c.name from sys.columns c join sys.objects o on o.object_id = c.object_id where o.type in ('U','V') order by o.name, c.column_id", base_)
    locale k = #j - 1
    pour chaque x dans j[k].l
      inserer(m.objs, sisinon(x[1] = "dbo", x[2], x[1] + "." + x[2]))
    suivant
    pour chaque x dans j[k + 1].l
      pour chaque n dans {minuscule(x[2]), minuscule(x[1] + "." + x[2])}
        si m.cols[n] = nul
          m.cols[n] = {}
        finsi
        inserer(m.cols[n], x[3])
      suivant
    suivant
    pour chaque q dans {sisinon(SV.nim, "select name from sys.lucene_indexes", ""), "select name from sys.xml_schema_collections where name <> 'sys'", ;
                        "select name from sys.synonyms", "select name from sys.servers where is_linked = 1"}
      si q <> ""
        pour chaque x dans SV_L(q, base_)
          inserer(m.objs, x[1])
        suivant
      finsi
    suivant
  capturer e
    SV_DIRE("Saisie assistée : " + e)
  finessayer
  SV.meta = m
  SV.metabase = base_
  SV_NOMS()
retourner

procedure SV_NOMS()
  && noms proposés par l'éditeur : objets, « table.colonne », « alias.colonne », variables et tables temporaires
  locale d = SV_DOC()
  si SV.meta = nul
    retourner
  finsi
  locale r = {}
  pour chaque o dans SV.meta.objs
    inserer(r, o)
  suivant
  pour chaque t, cs dans SV.meta.cols
    si non contient(t, ".")
      pour chaque c dans cs
        inserer(r, minuscule(t) + "." + c)
      suivant
    finsi
  suivant
  si d <> nul
    locale vus = {}
    locale j = {}
    pour chaque x dans BL_JETONS(gauche(SV.ed:texte(d.uid), 60000))
      si x.k <> "C" et x.k <> "S"
        inserer(j, x)
        si (x.k = "V" ou x.k = "T") et vus[x.u] = nul
          vus[x.u] = vrai
          inserer(r, x.o)
        finsi
      finsi
    suivant
    locale i = 1
    tantque i < #j
      si "|" + j[i].u + "|" $ "|FROM|JOIN|UPDATE|INTO|MERGE|USING|,|"
        locale n = minuscule(SV_SANS_CROCHETS(j[i + 1].o))
        locale k = i + 2
        tantque j[k] <> nul et j[k].o = "." et j[k + 1] <> nul
          n = minuscule(SV_SANS_CROCHETS(j[k + 1].o))
          k += 2
        fintantque
        si j[k] <> nul et j[k].u = "AS"
          k += 1
        finsi
        si j[k] <> nul et (j[k].k = "W" ou j[k].k = "I") et SV.meta.cols[n] <> nul et non BL_MOT_CLE(j[k].u)
          locale al = SV_SANS_CROCHETS(j[k].o)
          pour chaque c dans SV.meta.cols[n]
            inserer(r, al + "." + c)
          suivant
        finsi
      finsi
      i += 1
    fintantque
  finsi
  SV.ed:noms(r)
retourner

&&
&& Mode texte, comme « console -Q » et « console -i » : le programme affiche les résultats et se termine
&&

fonction SV_TEXTE_LOT(c, texte_)
  && renvoie le code de retour : 1 si une instruction a échoué
  SV.cnx = c
  locale f = SV_FIL(c.base)
  locale m = f:recevoir(20)
  si m = nul ou m.k = "perdu"
    ? "Connexion impossible : " + sisinon(m = nul, "pas de réponse", SV_MSG(m.msg))
    retourner 1
  finsi
  locale rc = 0
  pour chaque b dans SV_LOTS(texte_, 0)
    f:envoyer({t = "sql", sql = b.sql, max = 0})
    locale g = nul
    tantque vrai
      m = f:recevoir(3600)
      si m = nul
        retourner 1
      finsi
      faire cas
      cas m.k = "colonnes"
        SV_TEXTE_GRILLE(g)
        g = {cols = m.c, l = {}}
      cas m.k = "lignes"
        pour chaque l dans m.l
          inserer(g.l, l)
        suivant
      cas m.k = "erreur"
        SV_TEXTE_GRILLE(g)
        g = nul
        rc = 1
        ? "Msg " + m.num + ", niveau " + m.niv + ", ligne " + (b.ligne + m.ligne - 1) + sisinon(m.proc = "", "", " (" + m.proc + ")")
        ? m.msg
      cas m.k = "info"
        si m.num <> 5701 et m.num <> 5703
          SV_TEXTE_GRILLE(g)
          g = nul
          ? m.msg
        finsi
      cas m.k = "fin"
        sortir
      cas m.k = "perdu"
        ? "Connexion perdue : " + m.msg
        retourner 1
      fincas
    fintantque
    SV_TEXTE_GRILLE(g)
  suivant
  f:envoyer({t = "fermer"})
retourner rc

procedure SV_TEXTE_GRILLE(g)
  si g = nul
    retourner
  finsi
  locale w = {}
  pour j = 1 a #g.cols
    locale n = longueur(g.cols[j].nom)
    pour chaque l dans g.l
      n = max(n, longueur(SV_VUE(l[j])))
    suivant
    inserer(w, min(n, 60))
  suivant
  locale t = {}
  locale s = {}
  pour j = 1 a #g.cols
    inserer(t, g.cols[j].nom + espace(max(0, w[j] - longueur(g.cols[j].nom))))
    inserer(s, repliquer("-", w[j]))
  suivant
  ? rognerd(joindre(t, "  "))
  ? joindre(s, "  ")
  pour chaque l dans g.l
    locale x = {}
    pour j = 1 a #l
      locale v = SV_VUE(l[j])
      locale p = espace(max(0, w[j] - longueur(v)))
      inserer(x, sisinon(g.cols[j].num, p + v, v + p))
    suivant
    ? rognerd(joindre(x, "  "))
  suivant
  ? "(" + #g.l + " ligne(s))"
  ? ""
retourner
