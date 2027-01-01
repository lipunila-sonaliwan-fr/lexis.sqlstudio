&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : menus, raccourcis, dialogues (importation, conception, projet), à propos.

fonction MENUS()
retourner { ;
  {"Fichier", {"Nouveau projet…", "Ouvrir un projet…", "-", "Importer…", "Démonstration", "-", ;
               "Exporter la documentation…", "-", "Vider le projet…", "-", "Quitter"}}, ;
  {"Affichage", {"Vue globale (Origine)", "Niveau 0 · Entreprise", "Niveau 1 · Modules", "Niveau 2 · Sous-modules", ;
                 "Niveau 3 · Objets SQL", "Niveau 4 · Flux", "Niveau 5 · Instructions SQL", "-", "Carte", "Réseau de dépendances", ;
                 "Analyses", "Processus métier", "Atelier SQL (serveur)", "-", "Liens sur la carte", "Mini-carte", "Animations", "-", "Thème sombre / clair", ;
                 "Fiche (panneau de droite)"}}, ;
  {"Analyse", {"Relancer les analyses (F5)", "Rapport d'analyse", "Schéma fonctionnel", "-", "Réseau de l'objet sélectionné"}}, ;
  {"Serveur", {"Connexion…", "Nouveau script", "Ouvrir un script…", "Enregistrer le script", "-", "Exécuter (F5)", "Annuler (Maj+F5)", "Mesurer (F7)", "-", ;
               "Déboguer (Alt+F5)", "Condition du point d'arrêt… (Maj+F9)", "-", "Définition (F12)", "Outils… (F2)", "Actions sur l'objet choisi…", "-", ;
               "Importer la base dans la carte", "Exporter le résultat…", "Se déconnecter"}}, ;
  {"IA", {"Expliquer l'objet sélectionné", "Documenter l'objet sélectionné", "Dépendances cachées de l'objet", "-", ;
          "Générer une procédure à partir d'une description…", "-", "Arrêter la rédaction", "Moteur de l'assistant…"}}, ;
  {"Aide", {"Prise en main", "Raccourcis clavier", "À propos"}}}

procedure CONSTRUIRE_MENUS(m)
  pour chaque groupe dans MENUS()
    pour chaque e dans groupe[2]
      m:ajouter(groupe[1], e)
    suivant
  suivant
retourner

procedure MENU(ev)
  locale choix = ev.texte
  si ev.chemin <> nul
    choix = ev.chemin[#ev.chemin]
  finsi
  faire cas
  cas choix = "Nouveau projet…"
    CMD_NOUVEAU_PROJET(nul)
  cas choix = "Ouvrir un projet…"
    CMD_OUVRIR_PROJET(nul)
  cas choix = "Importer…"
    CMD_IMPORTER(nul)
  cas choix = "Démonstration"
    CMD_DEMO(nul)
  cas choix = "Exporter la documentation…"
    CMD_EXPORTER_DOC(nul)
  cas choix = "Vider le projet…"
    si ui.confirmer("Retirer tout le patrimoine de ce projet (les bases d'origine ne sont pas touchées) ?")
      IM_VIDER()
      RECHARGER()
      STU.sel = nul
      STATUT("Projet vidé.")
    finsi
  cas choix = "Quitter"
    fen:fermer()
  cas choix = "Vue globale (Origine)"
    W.vues.valeur = 1
    CA_GLOBAL()
  cas commencepar(choix, "Niveau ")
    CA_NIVEAU(valeur(souschaine(choix, 8, 1)))
  cas choix = "Carte"
    W.vues.valeur = 1
    VUE_CHANGEE(nul)
  cas choix = "Réseau de dépendances" ou choix = "Réseau de l'objet sélectionné"
    si STU.sel <> nul
      RE_MONTRER(STU.sel)
    sinon
      W.vues.valeur = 2
    finsi
  cas choix = "Analyses" ou choix = "Rapport d'analyse"
    CMD_VOIR_ANALYSES(nul)
  cas choix = "Atelier SQL (serveur)"
    CMD_SERVEUR(nul)
  cas choix = "Processus métier" ou choix = "Schéma fonctionnel"
    CMD_SCHEMA(nul)
  cas choix = "Liens sur la carte"
    REG.liens = non REG.liens
    ECRIRE_REGLAGES()
    STU.sale = vrai
  cas choix = "Mini-carte"
    REG.minicarte = non REG.minicarte
    ECRIRE_REGLAGES()
    STU.sale = vrai
  cas choix = "Animations"
    REG.animation = non REG.animation
    ECRIRE_REGLAGES()
    STATUT("Animations " + sisinon(REG.animation, "activées", "désactivées"))
  cas choix = "Thème sombre / clair"
    CMD_THEME(nul)
  cas choix = "Fiche (panneau de droite)"
    CMD_PANNEAU(nul)
  cas choix = "Relancer les analyses (F5)"
    CMD_ANALYSER(nul)
  cas choix = "Expliquer l'objet sélectionné"
    FICHE_EXPLIQUER(nul)
  cas choix = "Documenter l'objet sélectionné"
    si STU.sel <> nul
      IA_PANNEAU_ACTION("documenter", STU.sel)
    finsi
  cas choix = "Dépendances cachées de l'objet"
    si STU.sel <> nul
      IA_PANNEAU_ACTION("cachees", STU.sel)
    finsi
  cas choix = "Générer une procédure à partir d'une description…"
    CMD_CONCEVOIR(nul)
  cas choix = "Arrêter la rédaction"
    IA_ARRETER()
  cas choix = "Moteur de l'assistant…"
    IA_REGLAGES(nul)
  cas choix = "Connexion…"
    SV_MONTRER()
    SV_DIALOGUE(nul)
  cas choix = "Nouveau script"
    SV_NOUVEAU_EV(nul)
  cas choix = "Ouvrir un script…"
    SV_OUVRIR_EV(nul)
  cas choix = "Enregistrer le script"
    SV_ENREGISTRER(faux)
  cas choix = "Exécuter (F5)"
    SV_MONTRER()
    SV_F5()
  cas choix = "Annuler (Maj+F5)"
    SV_ARRETER_EV(nul)
  cas choix = "Mesurer (F7)"
    SV_MESURER_EV(nul)
  cas choix = "Déboguer (Alt+F5)"
    SV_MONTRER()
    DG_DEMARRER_EV(nul)
  cas choix = "Condition du point d'arrêt… (Maj+F9)"
    DG_CONDITION_EV(nul)
  cas choix = "Définition (F12)"
    EX_DEFINITION(SV.ed:motcourant())
  cas choix = "Outils… (F2)"
    SV_MONTRER()
    EX_OUTILS_EV(nul)
  cas choix = "Actions sur l'objet choisi…"
    SV_MONTRER()
    EX_ACTIONS_EV(nul)
  cas choix = "Importer la base dans la carte"
    si SV_PRET()
      essayer
        EX_VERS_CARTE(sisinon(SV_DOC() = nul, SV.cnx.base, SV_DOC().base))
      capturer e
        ui.alerte(SV_MSG(e), "stop", "Importer")
      finessayer
    finsi
  cas choix = "Exporter le résultat…"
    SV_EXPORTER_EV(nul)
  cas choix = "Se déconnecter"
    SV_FERMER_SESSIONS()
    SV.cnx = nul
    SV.lcnx.valeur = "non connecté"
    SV.bcnx.texte = "⛁ Connecter…"
    EX.arbre:vider()
    SV_RAFRAICHIR()
  cas choix = "Prise en main"
    W.fiche.valeur = ACCUEIL()
    W.droite.valeur = 1
  cas choix = "Raccourcis clavier"
    W.fiche.valeur = MD(AIDE_RACCOURCIS())
    W.droite.valeur = 1
  cas choix = "À propos"
    ui.alerte("SQL Studio 1.1" + car(10) + car(10) +
              "Analyser, concevoir, documenter et maintenir des systèmes SQL complexes." + car(10) +
              "- Écrit en Lexis+" + car(10) +
              "- Entrepôt DuckDB local → https://duckdb.org" + car(10) + car(10) +
              "Tous droits réservés 2026 - Jean-Marc QUÉRÉ" + car(10) +
              "⛶ https://sonaliwan.fr  ✉ metalab(at)sonaliwan.fr" + car(10) +
              "SIRET 13033319800013"
              , "information", "À propos")
  fincas
retourner

fonction AIDE_RACCOURCIS()
retourner "# Raccourcis" + car(10) + car(10) + ;
  "| Touche | Action |" + car(10) + "| --- | --- |" + car(10) + ;
  "| Molette | zoom autour du pointeur (carte) · défilement (blocs) |" + car(10) + ;
  "| Ctrl + molette | zoom (vue graphique des blocs) |" + car(10) + ;
  "| Glisser | déplacer la vue · déplacer un bloc · déposer un bloc de la palette |" + car(10) + ;
  "| Double-clic | entrer dans un conteneur · ouvrir l'éditeur · ouvrir un dossier ou une routine appelée |" + car(10) + ;
  "| Flèches, + / - | se déplacer, zoomer (carte) |" + car(10) + ;
  "| Entrée | entrer / ouvrir la sélection |" + car(10) + ;
  "| Échap, Retour arrière | remonter d'un niveau (carte) |" + car(10) + ;
  "| Origine | vue globale |" + car(10) + ;
  "| Ctrl+1 … Ctrl+6 | niveaux 0 à 5 |" + car(10) + ;
  "| Ctrl+K | rechercher |" + car(10) + ;
  "| Ctrl+S | enregistrer l'éditeur courant |" + car(10) + ;
  "| Ctrl+W | fermer l'éditeur courant |" + car(10) + ;
  "| Suppr | supprimer le bloc sélectionné (éditeur) |" + car(10) + ;
  "| F5 | relancer les analyses |" + car(10) + car(10) + ;
  "## Onglet ⛁ Serveur" + car(10) + car(10) + ;
  "| Touche | Action |" + car(10) + "| --- | --- |" + car(10) + ;
  "| F5, Ctrl+E | exécuter la sélection ou le script ; continuer pendant une pause |" + car(10) + ;
  "| Maj+F5 | annuler l'exécution, arrêter le débogage |" + car(10) + ;
  "| F7 | mesurer : arbre des volumes et conseils |" + car(10) + ;
  "| Alt+F5 | déboguer pas à pas |" + car(10) + ;
  "| F9 · Maj+F9 | point d'arrêt · sa condition |" + car(10) + ;
  "| F10 · F11 · Maj+F11 | pas · entrer · sortir (ou Alt+N, Alt+I, Alt+O) |" + car(10) + ;
  "| Alt+P · Alt+E · Alt+W | interrompre · évaluer · espion |" + car(10) + ;
  "| F12 | définition de l'objet sous le curseur |" + car(10) + ;
  "| F2 | outils : surveiller, entretenir, modèles |" + car(10) + ;
  "| Clic droit, Espace | actions sur l'objet choisi dans l'explorateur |" + car(10) + ;
  "| Ctrl+Espace | saisie assistée |" + car(10) + ;
  "| Ctrl+N, O, S, W | nouveau, ouvrir, enregistrer, fermer un script |" + car(10) + ;
  "| Ctrl+F, Ctrl+H, F3, Ctrl+G | chercher, remplacer, suivant, aller à la ligne |" + car(10) + ;
  "| Ctrl+K | commenter |" + car(10) + ;
  "| Alt+1 … Alt+5 | volets Résultats, Messages, Arbre, Conseils, Débogage |"

procedure RACCOURCI(ev)
  locale m = MODS(ev)
  locale t = ev.touche
  si t = nul
    retourner
  finsi
  si VUE_ACTIVE() = 5
    && l'onglet Serveur a ses propres raccourcis
    si SV_TOUCHE(t, m)
      retourner
    finsi
  finsi
  si m.cmd
    faire cas
    cas t = 107
      W.recherche:focus()
    cas t = 115
      ED_ENREGISTRER_EV(nul)
    cas t = 119
      ED_FERMER_EV(nul)
    cas t = 48
      W.vues.valeur = 1
      CA_GLOBAL()
    cas t >= 49 et t <= 54
      CA_NIVEAU(t - 49)
    fincas
  sinonsi t = 1073741886
    CMD_ANALYSER(nul)
  finsi
retourner

&&
&& Projets
&&

procedure CMD_OUVRIR_PROJET(ev)
  locale p = ui.ouvrirfichier{titre = "Ouvrir un projet SQL Studio (studio.duckdb)", filtre = "Projet|studio.duckdb|DuckDB|*.duckdb"}
  si p <> nul
    CHANGER_PROJET(fichier.dossier(p))
  finsi
retourner

procedure CMD_NOUVEAU_PROJET(ev)
  locale p = ui.enregistrerfichier{titre = "Nouveau projet : choisissez son dossier et son nom", nom = "studio.duckdb", filtre = "Projet|*.duckdb"}
  si p <> nul
    locale d = fichier.dossier(p)
    si fichier.nom(p) <> "studio.duckdb"
      d = fichier.joindre(fichier.dossier(p), remplacertexte(fichier.nom(p), ".duckdb", ""))
    finsi
    CHANGER_PROJET(d)
  finsi
retourner

procedure CHANGER_PROJET(d)
  && le projet change : on relance le programme sur le nouveau dossier (état propre)
  pour chaque doc dans ED.docs
    si doc.modifie et doc.parent_doc = nul
      si non ui.confirmer("Des éditeurs ne sont pas enregistrés. Changer de projet quand même ?")
        retourner
      finsi
      sortir
    finsi
  suivant
  REG.projet = d
  ECRIRE_REGLAGES()
  fermerbase()
  OUVRIR_STUDIO(d)
  STU.dossier = d
  pour chaque doc dans copier(ED.docs)
    doc.modifie = faux
    ED_FERMER(doc)
  suivant
  STU.sel = nul
  STU.cadre_initial = faux
  RECHARGER()
  fen.titre = "SQL Studio — " + fichier.nom(d)
  STATUT("Projet ouvert : " + d)
retourner

&&
&& Importation
&&

procedure CMD_IMPORTER(ev)
  locale d = ui.fenetre{titre = "Importer un patrimoine SQL", largeur = 660, hauteur = 410, parent = fen, modale = vrai, sombre = REG.sombre}
  d.marge = 14
  d.espacement = 8
  IMP = {fen = d}
  d:ajouter(ui.etiquette("Source à importer — la carte, les dépendances, les graphes internes et la documentation sont générés automatiquement :"))
  IMP.radio = d:ajouter(ui.radio("Projet AtlasSQL (SQL Server déjà analysé : atlas.duckdb)", ;
                                 "Projet VulcainSQL (Firebird déjà analysé : vulcain.duckdb)", ;
                                 "Base DuckDB (.duckdb)", ;
                                 "Scripts SQL (.sql : un fichier, ou tout son dossier)", ;
                                 "SQL Server en direct (extension DuckDB « mssql »)", ;
                                 "Firebird en direct (pilote natif)", ;
                                 "Base du serveur connecté (onglet Serveur : serveur.exe ou SQL Server, sans extension)"))
  IMP.radio.valeur = sisinon(SV.ctl = nul, "1", "7")
  d:ajouter(ui.etiquette("Dialecte des scripts"))
  IMP.dial = d:ajouter(ui.combo())
  IMP.dial:ajouter("T-SQL (SQL Server)")
  IMP.dial:ajouter("PSQL (Firebird)")
  IMP.dial:ajouter("SQL DuckDB / PostgreSQL")
  IMP.dial.valeur = "1"
  locale r = d:ajouter(ui.rangee())
  locale bo = r:ajouter(ui.bouton("Continuer…", {defaut = vrai}))
  bo.surclic = @IMPORT_CONTINUER
  locale ba = r:ajouter(ui.bouton("Annuler", {annuler = vrai}))
  ba.surclic = @IMPORT_ANNULER
retourner

procedure IMPORT_ANNULER(ev)
  IMP.fen:fermer()
retourner

procedure IMPORT_CONTINUER(ev)
  locale choix = valeur(IMP.radio.valeur)
  locale dial = ED_DIALECTE_INDEX(valeur(IMP.dial.valeur))
  IMP.fen:fermer()
  locale n = 0
  essayer
    faire cas
    cas choix = 1 ou choix = 2
      locale p = ui.ouvrirfichier{titre = sisinon(choix = 1, "Projet AtlasSQL : atlas.duckdb", "Projet VulcainSQL : vulcain.duckdb"), filtre = "DuckDB|*.duckdb"}
      si p = nul
        retourner
      finsi
      STATUT("Importation du projet…")
      n = IM_PROJET(p, sisinon(choix = 1, "tsql", "psql"))
    cas choix = 3
      locale p = ui.ouvrirfichier{titre = "Base DuckDB", filtre = "DuckDB|*.duckdb|Tous|*"}
      si p = nul
        retourner
      finsi
      STATUT("Importation de la base DuckDB…")
      n = IM_DUCKDB(p)
    cas choix = 4
      locale p = ui.ouvrirfichier{titre = "Script SQL (un fichier du dossier à importer)", filtre = "SQL|*.sql|Tous|*"}
      si p = nul
        retourner
      finsi
      locale cible = p
      si ui.confirmer("Importer tous les scripts .sql du dossier « " + fichier.nom(fichier.dossier(p)) + " » (et de ses sous-dossiers) ?" + car(10) + ;
                      "Non : seulement « " + fichier.nom(p) + " ».")
        cible = fichier.dossier(p)
      finsi
      STATUT("Importation des scripts…")
      n = IM_SCRIPTS(cible, dial)
    cas choix = 5
      locale srv = ui.demander("Serveur SQL Server (hôte, hôte\instance ou hôte,port)", "localhost")
      si srv = nul
        retourner
      finsi
      locale base_ = ui.demander("Base de données", "")
      si base_ = nul ou base_ = ""
        retourner
      finsi
      locale u = ui.demander("Utilisateur SQL (vide : authentification Windows)", "")
      locale cnx = {serveur = srv, base = base_, auth = sisinon(u = nul ou u = "", "windows", "sql"), utilisateur = u, confiance = vrai}
      si cnx.auth = "sql"
        cnx.motdepasse = ui.demandersecret("Mot de passe de " + u + " (non enregistré)")
        si cnx.motdepasse = nul
          retourner
        finsi
      finsi
      STATUT("Connexion à SQL Server…")
      n = IM_MSSQL(cnx)
    cas choix = 6
      locale b = ui.demander("Base Firebird (hôte:chemin/base.fdb, hôte/port:alias ou fichier local)", "localhost:employee")
      si b = nul ou b = ""
        retourner
      finsi
      locale u = ui.demander("Utilisateur", "SYSDBA")
      locale mdp = ui.demandersecret("Mot de passe de " + u + " (non enregistré)")
      si mdp = nul
        retourner
      finsi
      STATUT("Connexion à Firebird…")
      n = IM_FIREBIRD({base = b, utilisateur = u, motdepasse = mdp})
    cas choix = 7
      si SV.ctl = nul
        SV_MONTRER()
        SV_DIALOGUE(nul)
        STATUT("Connectez-vous, puis recommencez l'importation (ou clic droit sur la base › Importer dans la carte).")
        retourner
      finsi
      locale bs = ui.demander("Base à importer depuis " + SV.cnx.hote + "," + SV.cnx.port, sisinon(SV_DOC() = nul, SV.cnx.base, SV_DOC().base))
      si bs = nul ou bs = ""
        retourner
      finsi
      STATUT("Importation de " + bs + "…")
      n = IM_SERVEUR(bs)
    fincas
  capturer e
    ui.alerte("Importation impossible :" + car(10) + car(10) + chaine(e), "erreur", "Importer")
    STATUT("Importation interrompue.")
    retourner
  finessayer
  RECHARGER()
  STU.cadre_initial = faux
  W.vues.valeur = 1
  STATUT(n + " objets importés : carte, dépendances et analyses générées.")
retourner

&&
&& Conception : procédure à partir d'une description métier
&&

procedure CMD_CONCEVOIR(ev)
  locale d = ui.fenetre{titre = "Concevoir une procédure", largeur = 640, hauteur = 360, parent = fen, modale = vrai, sombre = REG.sombre}
  d.marge = 14
  d.espacement = 8
  CONC = {fen = d}
  d:ajouter(ui.etiquette("Décrivez le traitement métier (les tables du projet sont reconnues par leur nom) :"))
  CONC.desc = d:ajouter(ui.saisie{texte = "Créer une procédure de génération de facture avec contrôle TVA et validation client", multiligne = vrai})
  CONC.desc.hauteurfixe = 110
  d:ajouter(ui.etiquette("Dialecte cible"))
  CONC.dial = d:ajouter(ui.combo())
  CONC.dial:ajouter("T-SQL (SQL Server)")
  CONC.dial:ajouter("PSQL (Firebird)")
  CONC.dial:ajouter("PL/pgSQL (DuckDB, PostgreSQL)")
  CONC.dial.valeur = chaine(ED_INDEX_DIALECTE(REG.dialecte_cible))
  locale info = d:ajouter(ui.etiquette("Moteur : " + IA_LIBELLE_MOTEUR() + " — la procédure s'ouvre en brouillon dans l'éditeur hybride."))
  info.couleur = "#94A3B8"
  locale r = d:ajouter(ui.rangee())
  locale bo = r:ajouter(ui.bouton("✦ Générer", {defaut = vrai}))
  bo.surclic = @CONCEVOIR_OK
  locale ba = r:ajouter(ui.bouton("Annuler", {annuler = vrai}))
  ba.surclic = @CONCEVOIR_ANNULER
retourner

procedure CONCEVOIR_ANNULER(ev)
  CONC.fen:fermer()
retourner

procedure CONCEVOIR_OK(ev)
  locale desc = rogner(CONC.desc.valeur)
  locale dial = ED_DIALECTE_INDEX(valeur(CONC.dial.valeur))
  CONC.fen:fermer()
  si desc = ""
    retourner
  finsi
  REG.dialecte_cible = dial
  ECRIRE_REGLAGES()
  STATUT("Génération…")
  locale M = IA_GENERER_PROCEDURE(desc, dial)
  locale nom = sisinon(M.entete = nul ou M.entete.nom = nul, "NOUVELLE_PROCEDURE", M.entete.nom)
  ED_OUVRIR_BROUILLON(nom, M)
  locale doc = ED_COURANT()
  si doc <> nul
    doc.description = desc
  finsi
  STATUT("Brouillon « " + nom + " » : " + BL_NB_BLOCS(M.corps) + " blocs. Relisez, ajustez, puis ✓ Enregistrer pour l'ajouter au projet.")
retourner
