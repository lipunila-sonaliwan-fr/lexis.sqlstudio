&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : éditeur hybride d'un objet (une vue par onglet de la zone centrale).
&&
&& Cinq vues, toujours synchronisées sur le même modèle de blocs :
&&   ◆ Graphique      blocs façon Scratch : palette, glisser-déposer, blocs en C, notes
&&   ⌨ SQL            texte généré dans le dialecte choisi (T-SQL, PSQL, PL/pgSQL), relu à la demande
&&   ⇄ Dépendances    réseau amont / aval de l'objet
&&   ≣ Documentation Markdown (générée puis modifiable, enregistrée dans le projet)
&&   ✦ IA             explications, documentation, dépendances cachées, code mort, optimisations
&& L'inspecteur (à droite) montre le bloc sélectionné : icône, couleur, paramètres, description,
&& SQL associé ; ses modifications réécrivent le SQL (graphe -> SQL).
&& Un bloc composé (IF, boucle, TRY…) s'ouvre comme un dossier dans un nouvel onglet ; un appel
&& de procédure ouvre la procédure appelée : la profondeur est illimitée.

fonction ED_PALETTE_L()
retourner 196

fonction ED_LARGEUR_BLOC()
retourner 560

procedure ED_INIT()
  ED = {docs = {}}
retourner

fonction ED_COURANT()
  locale p = PAGE_ACTIVE()
  si p = nul
    retourner nul
  finsi
  pour chaque d dans ED.docs
    si d.page = p
      retourner d
    finsi
  suivant
retourner nul

fonction ED_DE(ev)
  pour chaque d dans ED.docs
    si d.toile = ev.id ou d.toile = ev.courant
      retourner d
    finsi
  suivant
retourner ED_COURANT()

fonction ED_RACINE(doc)
  locale d = doc
  tantque d.parent_doc <> nul
    d = d.parent_doc
  fintantque
retourner d

procedure ED_TIC()
  pour chaque d dans ED.docs
    si d.sale et d.toile <> nul
      d.sale = faux
      essayer
        ED_RENDRE(d)
      capturer e
        STATUT("Éditeur : " + COURT(chaine(e), 160))
      finessayer
    finsi
  suivant
retourner

&&
&& Ouverture
&&

procedure ED_OUVRIR(id, bloc_id)
  locale nd = ST_NOEUD(id)
  si nd = nul
    retourner
  finsi
  pour chaque d dans ED.docs
    si d.id = id et d.parent_doc = nul
      ACTIVER_PAGE(d.page)
      si bloc_id <> nul
        d.sel = bloc_id
        ED_INSPECTER(d)
      finsi
      d.sale = vrai
      retourner
    finsi
  suivant
  locale M = ST_MODELE(id)
  && copie de travail : l'éditeur ne modifie pas le cache de la carte avant l'enregistrement
  locale def = ST_DEFINITION(id)
  si def <> nul et def <> ""
    M = BL_ANALYSER(def, sisinon(nd.dialecte = nul, "tsql", nd.dialecte))
  finsi
  locale doc = ED_CREER(GENRE_INFO(nd.genre).ico + " " + nd.nom, M, id, nul)
  doc.sel = bloc_id
  ED_INSPECTER(doc)
retourner

procedure ED_OUVRIR_BROUILLON(titre, M)
  && procédure générée (IA, description métier) : pas encore dans le projet
  locale doc = ED_CREER("✦ " + titre, M, nul, nul)
  doc.modifie = vrai
  ED_TITRE(doc)
retourner

procedure ED_OUVRIR_SOUS(doc, bloc_id)
  && dossier : un bloc composé dans son propre graphe (même modèle partagé)
  locale e = doc.M.index[chaine(bloc_id)]
  si e = nul ou non BL_COMPOSE(e.noeud)
    retourner
  finsi
  locale M2 = {entete = nul, corps = {e.noeud}, dialecte = doc.M.dialecte, commentaire = {}, vars = doc.M.vars, sous = vrai}
  BL_NUMEROTER(M2)
  ED_CREER("↳ " + COURT(BL_TITRE(e.noeud), 28), M2, doc.id, doc)
  BL_NUMEROTER(doc.M)
retourner

fonction ED_CREER(titre, M, id, parent_doc)
  locale page = AJOUTER_PAGE(titre)
  locale doc = {id = id, M = M, page = page, sel = nul, cam = {x = -30, y = -30, z = 1}, sale = vrai, modifie = faux, ;
                parent_doc = parent_doc, drag = nul, pal_defil = 0, boites = {}, palette = {}, titre_base = titre, ;
                dialecte = sisinon(M.dialecte = nul, "tsql", M.dialecte), fil = {}, dim_w = 0, dim_h = 0, W = 900, H = 600}
  && barre de l'éditeur
  locale barre = page:ajouter(ui.rangee())
  barre.ancrage = "haut"
  barre.marge = 4
  barre.espacement = 6
  doc.lbl = barre:ajouter(ui.etiquette(titre))
  doc.lbl.poids = 1
  doc.lbl.couleur = "#E2E8F0"
  barre:ajouter(ui.etiquette("Dialecte"))
  doc.cdial = barre:ajouter(ui.combo())
  doc.cdial:ajouter("T-SQL (SQL Server)")
  doc.cdial:ajouter("PSQL (Firebird)")
  doc.cdial:ajouter("PL/pgSQL (DuckDB, PostgreSQL)")
  doc.cdial.valeur = chaine(ED_INDEX_DIALECTE(doc.dialecte))
  doc.cdial.largeurfixe = 220
  doc.cdial.surselection = @ED_DIALECTE
  OUTIL(barre, "SQL → Graphe", @ED_SQL_VERS_GRAPHE, "Relire le texte de la vue SQL et reconstruire les blocs")
  OUTIL(barre, "Graphe → SQL", @ED_GRAPHE_VERS_SQL, "Régénérer le SQL à partir des blocs")
  OUTIL(barre, "✓ Enregistrer", @ED_ENREGISTRER_EV, "Enregistrer le code dans le projet (Ctrl+S) : dépendances et analyses mises à jour")
  OUTIL(barre, "⛁ Publier", @ED_PUBLIER_EV, "Ouvrir le code dans l'onglet Serveur, en CREATE OR ALTER, prêt à être exécuté (F5)")
  OUTIL(barre, "Exporter .sql…", @ED_EXPORTER, "Enregistrer le SQL généré dans un fichier")
  OUTIL(barre, "⌖ Carte", @ED_SUR_CARTE, "Montrer l'objet sur la carte")
  OUTIL(barre, "✕", @ED_FERMER_EV, "Fermer cet éditeur (Ctrl+W)")
  && vues | inspecteur
  locale sep = page:ajouter(ui.separateur{vertical = vrai, position = 0.74})
  sep.ancrage = "centre"
  doc.vues = sep:ajouter(ui.onglets())
  locale p1 = doc.vues:ajouterpage("◆ Graphique", "bordure")
  doc.toile = p1:ajouter(ui.toile{mode = "lecture", clavier = vrai})
  doc.toile.ancrage = "centre"
  doc.toile.surmolette = @ED_MOLETTE
  doc.toile.surboutonbas = @ED_BAS
  doc.toile.surboutonhaut = @ED_HAUT
  doc.toile.surdeplacement = @ED_DEPLACE
  doc.toile.surdoubleclic = @ED_DOUBLE
  doc.toile.surtouchebas = @ED_CLAVIER
  doc.toile.surredimension = @ED_REDIM
  locale p2 = doc.vues:ajouterpage("⌨ SQL", "bordure")
  doc.ed = p2:ajouter(ui.editeur({onglets = faux, minicarte = faux}))
  doc.ed.ancrage = "centre"
  doc.uid = doc.ed:nouveau(sisinon(id = nul, "nouveau", chaine(id)) + ".sql")
  doc.ed:langage("sql", doc.uid)
  locale p3 = doc.vues:ajouterpage("⇄ Dépendances", "bordure")
  doc.reseau = RE_CREER(p3, faux)
  locale p4 = doc.vues:ajouterpage("≣ Documentation", "bordure")
  locale b4 = p4:ajouter(ui.rangee())
  b4.ancrage = "haut"
  b4.marge = 3
  OUTIL(b4, "✦ Générer", @ED_DOC_GENERER, "Générer la documentation de l'objet (moteur intégré ou modèle)")
  doc.bmodif = OUTIL(b4, "✎ Modifier", @ED_DOC_MODIFIER, "Modifier le Markdown")
  OUTIL(b4, "✓ Enregistrer", @ED_DOC_ENREGISTRER, "Enregistrer la documentation dans le projet")
  doc.mdoc = p4:ajouter(ui.markdown(""))
  doc.mdoc.ancrage = "centre"
  doc.sdoc = p4:ajouter(ui.saisie{texte = "", multiligne = vrai})
  doc.sdoc.ancrage = "bas"
  doc.sdoc.hauteurfixe = 220
  doc.sdoc.visible = faux
  locale p5 = doc.vues:ajouterpage("✦ IA", "bordure")
  locale b5 = p5:ajouter(ui.rangee())
  b5.ancrage = "haut"
  b5.marge = 3
  pour chaque a dans {{"Expliquer", "expliquer"}, {"Documenter", "documenter"}, {"Dépendances cachées", "cachees"}, ;
                      {"Code mort", "mort"}, {"Optimiser", "optimiser"}, {"Expliquer le bloc", "bloc"}, {"Schéma fonctionnel", "schema"}}
    locale b = b5:ajouter(ui.bouton(a[1], {plat = vrai}))
    b.nom = a[2]
    b.surclic = @ED_IA_ACTION
  suivant
  locale bas_ = p5:ajouter(ui.rangee())
  bas_.ancrage = "bas"
  doc.qia = bas_:ajouter(ui.saisie{indication = "Question sur cet objet… (ex. : que se passe-t-il si le client est inactif ?)"})
  doc.qia.poids = 1
  doc.qia.surtouchebas = @ED_IA_TOUCHE
  locale be = bas_:ajouter(ui.bouton("Envoyer"))
  be.surclic = @ED_IA_ENVOYER
  doc.mia = p5:ajouter(ui.markdown(IA_AIDE_OBJET()))
  doc.mia.ancrage = "centre"
  doc.vues.surchangement = @ED_VUE_CHANGEE
  && inspecteur
  locale insp = sep:ajouter(ui.panneau{disposition = "vertical", defilement = "vertical"})
  ED_CONSTRUIRE_INSPECTEUR(doc, insp)
  inserer(ED.docs, doc)
  ACTIVER_PAGE(page)
  ED_MAJ_SQL(doc)
  ED_DOC_AFFICHER(doc)
  si id <> nul
    RE_FOCUS(doc.reseau, id)
  finsi
retourner doc

fonction ED_INDEX_DIALECTE(d)
retourner sisinon(d = "psql", 2, sisinon(d = "pgsql", 3, 1))

fonction ED_NOM_DIALECTE(d)
retourner sisinon(d = "psql", "PSQL (Firebird)", sisinon(d = "pgsql", "PL/pgSQL (DuckDB, PostgreSQL)", "T-SQL (SQL Server)"))

fonction ED_DIALECTE_INDEX(i)
retourner sisinon(i = 2, "psql", sisinon(i = 3, "pgsql", "tsql"))

procedure ED_TITRE(doc)
  doc.lbl.valeur = sisinon(ED_RACINE(doc).modifie, "● ", "") + doc.titre_base + sisinon(doc.id = nul, "  (brouillon, pas encore dans le projet)", "")
retourner

&&
&& Inspecteur du bloc sélectionné
&&

procedure ED_CONSTRUIRE_INSPECTEUR(doc, insp)
  insp.marge = 8
  insp.espacement = 4
  doc.i_type = insp:ajouter(ui.etiquette("Aucun bloc sélectionné"))
  doc.i_desc = insp:ajouter(ui.etiquette("Cliquez sur un bloc, ou sur un bloc de la palette pour l'ajouter."))
  doc.i_desc.couleur = "#94A3B8"
  doc.i_params = {}
  pour k = 1 a 7
    locale l = insp:ajouter(ui.etiquette(""))
    l.couleur = "#94A3B8"
    locale s = insp:ajouter(ui.saisie{texte = "", multiligne = vrai})
    s.hauteurfixe = 48
    inserer(doc.i_params, {lbl = l, saisie = s, cle = nul})
    l.visible = faux
    s.visible = faux
  suivant
  locale lc = insp:ajouter(ui.etiquette("Note (commentaire du bloc)"))
  lc.couleur = "#94A3B8"
  doc.i_comm = insp:ajouter(ui.saisie{texte = "", multiligne = vrai, indication = "Commentaire affiché à côté du bloc et écrit dans le SQL"})
  doc.i_comm.hauteurfixe = 46
  locale ls = insp:ajouter(ui.etiquette("SQL associé (modifiable)"))
  ls.couleur = "#94A3B8"
  doc.i_sql = insp:ajouter(ui.saisie{texte = "", multiligne = vrai})
  doc.i_sql.hauteurfixe = 130
  doc.i_deps = insp:ajouter(ui.etiquette(""))
  doc.i_deps.couleur = "#FCA5A5"
  locale r1 = insp:ajouter(ui.rangee())
  OUTIL(r1, "✓ Appliquer", @ED_APPLIQUER, "Appliquer les paramètres (ou le SQL modifié) au bloc")
  OUTIL(r1, "▲", @ED_MONTER, "Monter le bloc")
  OUTIL(r1, "▼", @ED_DESCENDRE, "Descendre le bloc")
  locale r2 = insp:ajouter(ui.rangee())
  OUTIL(r2, "⧉ Dupliquer", @ED_DUPLIQUER, "Dupliquer le bloc")
  OUTIL(r2, "✕ Supprimer", @ED_SUPPRIMER, "Supprimer le bloc (ou le glisser sur la palette)")
  OUTIL(r2, "↗ Ouvrir", @ED_OUVRIR_CIBLE, "Ouvrir la routine appelée, ou le bloc composé dans son propre graphe")
retourner

procedure ED_INSPECTER(doc)
  BL_NUMEROTER(doc.M)
  locale e = sisinon(doc.sel = nul, nul, doc.M.index[chaine(doc.sel)])
  si e = nul
    doc.i_type.valeur = "Aucun bloc sélectionné"
    doc.i_type.couleur = "#E2E8F0"
    doc.i_desc.valeur = "Cliquez sur un bloc, ou sur un bloc de la palette pour l'ajouter."
    pour chaque p dans doc.i_params
      p.lbl.visible = faux
      p.saisie.visible = faux
      p.cle = nul
    suivant
    doc.i_comm.valeur = ""
    doc.i_sql.valeur = ""
    doc.i_deps.valeur = ""
    retourner
  finsi
  locale nd = e.noeud
  locale t = BLOC_TYPE(nd.genre)
  locale fam = FAMILLE(t.fam)
  doc.i_type.valeur = t.ico + "  " + t.lib + "  ·  " + fam.lib
  doc.i_type.couleur = fam.coul
  doc.i_desc.valeur = t.desc + sisinon(nd.l1 = nul, "", "  (lignes " + nd.l1 + "–" + sisinon(nd.l2 = nul, nd.l1, nd.l2) + ")")
  locale params_ = t.params
  pour k = 1 a 7
    locale p = doc.i_params[k]
    si k <= #params_
      p.cle = params_[k]
      p.lbl.visible = vrai
      p.saisie.visible = vrai
      p.lbl.valeur = ED_LIBELLE_PARAM(params_[k])
      p.saisie.valeur = sisinon(nd.props[majuscule(params_[k])] = nul, "", chaine(nd.props[majuscule(params_[k])]))
    sinon
      p.cle = nul
      p.lbl.visible = faux
      p.saisie.visible = faux
    finsi
  suivant
  doc.i_comm.valeur = joindre(sisinon(nd.comm = nul, {}, nd.comm), car(10))
  si BL_COMPOSE(nd)
    && SQL d'un bloc composé : sa génération complète
    locale Wt = {lignes = {}, d = doc.dialecte, source = doc.M.dialecte}
    BL_GEN_NOEUD(Wt, nd, 0)
    doc.i_sql.valeur = joindre(Wt.lignes, car(10))
  sinon
    doc.i_sql.valeur = BL_SQL_SIMPLE(nd, {d = doc.dialecte, source = doc.M.dialecte})
  finsi
  doc.i_sql_origine = doc.i_sql.valeur
  && objets touchés par le bloc
  locale refs = ED_REFERENCES_BLOC(nd)
  doc.i_deps.valeur = sisinon(#refs = 0, "", "Objets : " + joindre(refs, ", "))
retourner

fonction ED_LIBELLE_PARAM(p)
  locale t = {colonnes = "Colonnes", into = "INTO (variables, table)", from = "FROM (sources et jointures)", where = "WHERE (filtre)", ;
              groupby = "GROUP BY", having = "HAVING", orderby = "ORDER BY", cible = "Table cible", source = "Source (SELECT, VALUES…)", ;
              set = "SET (affectations)", on = "Condition de correspondance (ON)", actions = "Actions WHEN …", cle = "Clé (conflit)", ;
              condition = "Condition", variable = "Variable", debut = "Début", fin = "Fin", requete = "Requête", variables = "Variables", ;
              curseur = "Nom du curseur", procedure = "Procédure", fonction = "Fonction", arguments = "Arguments", nom = "Nom", ;
              sens = "Sens (import / export)", chemin = "Fichier / chemin", objet = "Table ou requête", methode = "Méthode HTTP", url = "URL", ;
              destinataires = "Destinataires", sujet = "Sujet", serveur = "Serveur", valeur = "Valeur", action = "Action (BEGIN, COMMIT, ROLLBACK)", ;
              message = "Message"}
  locale l = t[majuscule(p)]
retourner sisinon(l = nul, p, l)

fonction ED_REFERENCES_BLOC(nd)
  && noms d'objets connus du projet cités par le bloc
  locale txt = sisinon(nd.sql = nul, "", nd.sql)
  pour chaque k, v dans nd.props
    si type(v) = "chaine"
      txt = txt + " " + v
    finsi
  suivant
  locale r = {}
  locale vus = {}
  pour chaque tk dans BL_JETONS(txt)
    si (tk.k = "W" ou tk.k = "I") et non BL_MOT_CLE(tk.u)
      locale n = majuscule(DERNIERE_PARTIE(tk.o))
      si vus[n] = nul
        vus[n] = vrai
        pour chaque k2, x dans STU.n
          si majuscule(x.nom) = n et x.niveau >= 3
            inserer(r, x.nom)
            sortir
          finsi
        suivant
      finsi
    finsi
  suivant
retourner r

procedure ED_APPLIQUER(ev)
  locale doc = ED_COURANT()
  si doc = nul ou doc.sel = nul
    retourner
  finsi
  BL_NUMEROTER(doc.M)
  locale e = doc.M.index[chaine(doc.sel)]
  si e = nul
    retourner
  finsi
  locale nd = e.noeud
  BL_OUBLIER(nd)
  && commentaire
  locale c = rogner(doc.i_comm.valeur)
  nd.comm = sisinon(c = "", {}, decouper(c, car(10)))
  && SQL modifié à la main (bloc simple) : le bloc est relu
  si non BL_COMPOSE(nd) et doc.i_sql.valeur <> doc.i_sql_origine
    locale M2 = BL_ANALYSER(doc.i_sql.valeur, doc.dialecte)
    si #M2.corps >= 1
      locale nv = M2.corps[1]
      nv.comm = nd.comm
      e.liste[e.pos] = nv
      si #M2.corps > 1
        pour k = 2 a #M2.corps
          inserer(e.liste, M2.corps[k], e.pos + k - 1)
        suivant
      finsi
      && la conversion de dialecte éventuelle est faite : le texte est celui du dialecte affiché
      si doc.dialecte <> doc.M.dialecte
        nv.modifie = vrai
      finsi
    finsi
  sinon
    pour chaque p dans doc.i_params
      si p.cle <> nul
        locale v = p.saisie.valeur
        si chaine(sisinon(nd.props[majuscule(p.cle)] = nul, "", nd.props[majuscule(p.cle)])) <> v
          nd.props[majuscule(p.cle)] = v
          nd.modifie = vrai
          nd.props.complexe = faux
        finsi
      finsi
    suivant
    && un bloc composé garde son SQL généré ; un bloc simple prend le texte de ses paramètres
    si non BL_COMPOSE(nd) et nd.modifie
      locale t = BL_SQL_DEPUIS_PARAMS(nd, doc.M.dialecte)
      si t <> nul
        nd.sql = t
      finsi
    finsi
  finsi
  ED_MODELE_CHANGE(doc)
retourner

procedure ED_MODELE_CHANGE(doc)
  locale r = ED_RACINE(doc)
  && le modèle peut être partagé (sous-graphes) : toutes les dispositions sont à refaire
  pour chaque d dans ED.docs
    d.dispo_sale = vrai
    d.sale = vrai
  suivant
  r.modifie = vrai
  BL_NUMEROTER(doc.M)
  doc.sale = vrai
  ED_TITRE(doc)
  ED_TITRE(r)
  ED_MAJ_SQL(r)
  si r <> doc
    ED_MAJ_SQL(doc)
  finsi
  ED_INSPECTER(doc)
retourner

procedure ED_MONTER(ev)
  ED_BOUGER(-1)
retourner

procedure ED_DESCENDRE(ev)
  ED_BOUGER(1)
retourner

procedure ED_BOUGER(sens)
  locale doc = ED_COURANT()
  si doc = nul ou doc.sel = nul
    retourner
  finsi
  BL_NUMEROTER(doc.M)
  locale nd = doc.M.index[chaine(doc.sel)].noeud
  BL_DEPLACER(doc.M, doc.sel, sens)
  doc.sel = nd.id
  ED_MODELE_CHANGE(doc)
retourner

procedure ED_DUPLIQUER(ev)
  locale doc = ED_COURANT()
  si doc = nul ou doc.sel = nul
    retourner
  finsi
  BL_NUMEROTER(doc.M)
  BL_DUPLIQUER(doc.M, doc.sel)
  ED_MODELE_CHANGE(doc)
retourner

procedure ED_SUPPRIMER(ev)
  locale doc = ED_COURANT()
  si doc = nul ou doc.sel = nul
    retourner
  finsi
  BL_NUMEROTER(doc.M)
  BL_SUPPRIMER(doc.M, doc.sel)
  doc.sel = nul
  ED_MODELE_CHANGE(doc)
retourner

procedure ED_OUVRIR_CIBLE(ev)
  locale doc = ED_COURANT()
  si doc = nul ou doc.sel = nul
    retourner
  finsi
  ED_OUVRIR_BLOC(doc, doc.sel)
retourner

procedure ED_OUVRIR_BLOC(doc, bloc_id)
  BL_NUMEROTER(doc.M)
  locale e = doc.M.index[chaine(bloc_id)]
  si e = nul
    retourner
  finsi
  locale nd = e.noeud
  si nd.genre = "CALL_PROC" ou nd.genre = "CALL_FUNC"
    locale cible = CA_ROUTINE(nd)
    si cible <> nul
      ED_OUVRIR(cible.id, nul)
    sinon
      STATUT("Routine « " + sisinon(nd.props.procedure = nul, sisinon(nd.props.fonction = nul, "?", nd.props.fonction), nd.props.procedure) + " » absente du projet.")
    finsi
  sinonsi BL_COMPOSE(nd)
    ED_OUVRIR_SOUS(doc, bloc_id)
  finsi
retourner

&&
&& Vue SQL, dialectes
&&

procedure ED_MAJ_SQL(doc)
  locale txt = ""
  essayer
    txt = BL_GENERER(doc.M, doc.dialecte)
  capturer e
    txt = "-- génération impossible : " + chaine(e)
  finessayer
  doc.ed:fixertexte(txt, doc.uid)
retourner

procedure ED_DIALECTE(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  doc.dialecte = ED_DIALECTE_INDEX(valeur(doc.cdial.valeur))
  ED_MAJ_SQL(doc)
  ED_INSPECTER(doc)
  doc.vues.valeur = 2
  STATUT("SQL généré en " + ED_NOM_DIALECTE(doc.dialecte) + sisinon(doc.dialecte <> doc.M.dialecte, " — conversion assistée, à relire avant usage", ""))
retourner

procedure ED_SQL_VERS_GRAPHE(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  locale txt = doc.ed:texte(doc.uid)
  locale M = BL_ANALYSER(txt, doc.dialecte)
  si doc.parent_doc <> nul
    STATUT("Relire le SQL d'un sous-graphe : faites-le depuis l'éditeur de l'objet entier.")
    retourner
  finsi
  doc.M = M
  doc.sel = nul
  ED_MODELE_CHANGE(doc)
  doc.vues.valeur = 1
  STATUT("Graphe reconstruit : " + BL_NB_BLOCS(M.corps) + " blocs" + sisinon(#M.erreurs > 0, " (" + #M.erreurs + " passage(s) conservé(s) tel quel)", ""))
retourner

procedure ED_GRAPHE_VERS_SQL(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  ED_MAJ_SQL(doc)
  doc.vues.valeur = 2
retourner

procedure ED_VUE_CHANGEE(ev)
  locale doc = ED_COURANT()
  si doc <> nul
    doc.sale = vrai
    si doc.reseau <> nul
      doc.reseau.sale = vrai
    finsi
  finsi
retourner

&&
&& Enregistrement, export, fermeture
&&

procedure ED_ENREGISTRER_EV(ev)
  locale doc = ED_COURANT()
  si doc <> nul
    ED_ENREGISTRER(ED_RACINE(doc))
  finsi
retourner

procedure ED_ENREGISTRER(doc)
  locale txt = BL_GENERER(doc.M, doc.M.dialecte)
  si doc.id = nul
    && nouvel objet : rangé dans le module « Conception »
    locale nom = sisinon(doc.M.entete = nul ou doc.M.entete.nom = nul, "NOUVELLE_PROCEDURE", doc.M.entete.nom)
    locale genre_ = sisinon(doc.M.entete = nul ou doc.M.entete.genre = nul ou doc.M.entete.genre = "", "PROCEDURE", doc.M.entete.genre)
    IM_INTEGRER({genre = "Studio", chemin = "conception", dialecte = doc.M.dialecte, module = "Conception"}, ;
                {{genre = genre_, nom = nom, sch = "", module = "Conception", sousmodule = "Nouveaux objets", dialecte = doc.M.dialecte, ;
                  definition = txt, description = doc.description}}, {}, {})
    doc.id = valeursql("select max(id) from noeuds where nom = ? and module = 'Conception'", nom)
  sinon
    requete("update noeuds set definition = ?, lignes_code = ? where id = ?", txt, #decouper(txt, car(10)), doc.id)
    requete("delete from liens where de = ? and origine in ('code', 'SQL dynamique')", doc.id)
    locale o = requete("select id, genre, module, dialecte from noeuds where id = ?", doc.id)[1]
    locale liens_ = {}
    locale vus = {}
    IM_SCANNER(o, BL_JETONS(txt), IM_INDEX_NOMS(), liens_, vus, faux)
    INSERER_LOT("liens", {DE = "INTEGER", VERS = "INTEGER", NATURE = "VARCHAR", CACHEE = "BOOLEAN", ORIGINE = "VARCHAR"}, liens_)
    AN_ANALYSER()
  finsi
  doc.modifie = faux
  RECHARGER()
  ED_TITRE(doc)
  si doc.reseau <> nul et doc.id <> nul
    RE_FOCUS(doc.reseau, doc.id)
  finsi
  STATUT("Enregistré : dépendances, analyses et carte mises à jour.")
retourner

procedure ED_PUBLIER_EV(ev)
  locale doc = ED_COURANT()
  si doc <> nul
    EX_PUBLIER(ED_RACINE(doc))
  finsi
retourner

procedure ED_EXPORTER(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  locale nom = sisinon(doc.M.entete = nul ou doc.M.entete.nom = nul, "script", doc.M.entete.nom)
  locale p = ui.enregistrerfichier{titre = "Exporter le SQL", nom = nom + ".sql", filtre = "SQL|*.sql"}
  si p <> nul
    fichier.ecrire(p, BL_GENERER(ED_RACINE(doc).M, doc.dialecte))
    STATUT("SQL exporté : " + p)
  finsi
retourner

procedure ED_SUR_CARTE(ev)
  locale doc = ED_COURANT()
  si doc <> nul et doc.id <> nul
    CA_ALLER(doc.id, vrai)
  finsi
retourner

procedure ED_FERMER_EV(ev)
  locale doc = ED_COURANT()
  si doc <> nul
    ED_FERMER(doc)
  finsi
retourner

procedure ED_FERMER(doc)
  si doc.modifie et doc.parent_doc = nul
    si non ui.confirmer("Fermer « " + doc.titre_base + " » sans enregistrer les modifications ?")
      retourner
    finsi
  finsi
  && les sous-graphes de ce document ferment avec lui
  locale garde = {}
  locale a_fermer = {}
  pour chaque d dans ED.docs
    si d = doc ou ED_RACINE(d) = doc
      inserer(a_fermer, d)
    sinon
      inserer(garde, d)
    finsi
  suivant
  ED.docs = garde
  locale rs = {}
  pour chaque R dans STU.reseaux
    locale garder = vrai
    pour chaque d dans a_fermer
      si d.reseau = R
        garder = faux
      finsi
    suivant
    si garder
      inserer(rs, R)
    finsi
  suivant
  STU.reseaux = rs
  pour chaque d dans a_fermer
    FERMER_PAGE(d.page)
  suivant
retourner

&&
&& Documentation
&&

procedure ED_DOC_AFFICHER(doc)
  locale md = nul
  si doc.id <> nul
    md = valeursql("select doc from noeuds where id = ?", doc.id)
  finsi
  si md = nul ou md = ""
    md = "*Pas encore de documentation.* Cliquez sur **✦ Générer** : le moteur intégré rédige une fiche à partir du code, " + ;
         "des blocs et des dépendances (un modèle de langage, s'il est réglé, la reformule)."
  finsi
  doc.doc_md = md
  doc.mdoc.valeur = MD(md)
retourner

procedure ED_DOC_GENERER(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  STATUT("Documentation en cours…")
  doc.doc_md = IA_DOCUMENTER(ED_RACINE(doc).id, ED_RACINE(doc).M)
  doc.mdoc.valeur = MD(doc.doc_md)
  doc.sdoc.valeur = doc.doc_md
  STATUT("Documentation générée — « ✓ Enregistrer » pour la garder dans le projet.")
retourner

procedure ED_DOC_MODIFIER(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  si doc.sdoc.visible
    doc.doc_md = doc.sdoc.valeur
    doc.mdoc.valeur = MD(doc.doc_md)
    doc.sdoc.visible = faux
    doc.bmodif.libelle = "✎ Modifier"
  sinon
    doc.sdoc.valeur = sisinon(doc.doc_md = nul, "", doc.doc_md)
    doc.sdoc.visible = vrai
    doc.bmodif.libelle = "◉ Aperçu"
  finsi
retourner

procedure ED_DOC_ENREGISTRER(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  si doc.sdoc.visible
    doc.doc_md = doc.sdoc.valeur
    doc.mdoc.valeur = MD(doc.doc_md)
  finsi
  locale r = ED_RACINE(doc)
  si r.id = nul
    STATUT("Enregistrez d'abord l'objet dans le projet.")
    retourner
  finsi
  requete("update noeuds set doc = ? where id = ?", doc.doc_md, r.id)
  STATUT("Documentation enregistrée.")
retourner

&&
&& IA de l'éditeur
&&

procedure ED_IA_ACTION(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  ED_IA(doc, ev.id.nom, nul)
retourner

procedure ED_IA_TOUCHE(ev)
  si ev.touche = 13 ou ev.touche = 1073741912
    ED_IA_ENVOYER(ev)
  finsi
retourner

procedure ED_IA_ENVOYER(ev)
  locale doc = ED_COURANT()
  si doc = nul
    retourner
  finsi
  locale q = rogner(doc.qia.valeur)
  si q = ""
    retourner
  finsi
  doc.qia.valeur = ""
  ED_IA(doc, "question", q)
retourner

procedure ED_IA(doc, action, question)
  locale r = ED_RACINE(doc)
  locale titre = ""
  locale rep = ""
  STATUT("Assistant…")
  essayer
    faire cas
    cas action = "expliquer"
      titre = "Explication"
      rep = IA_EXPLIQUER(r.id, r.M)
    cas action = "documenter"
      titre = "Documentation"
      rep = IA_DOCUMENTER(r.id, r.M)
    cas action = "cachees"
      titre = "Dépendances cachées"
      rep = IA_CACHEES(r.id, r.M)
    cas action = "mort"
      titre = "Code mort et objets inutilisés"
      rep = IA_MORT(r.id, r.M)
    cas action = "optimiser"
      titre = "Optimisations"
      rep = IA_OPTIMISER(r.id, r.M)
    cas action = "schema"
      titre = "Schéma fonctionnel"
      rep = IA_SCHEMA_OBJET(r.id, r.M)
    cas action = "bloc"
      BL_NUMEROTER(doc.M)
      locale e = sisinon(doc.sel = nul, nul, doc.M.index[chaine(doc.sel)])
      titre = "Bloc"
      rep = sisinon(e = nul, "Sélectionnez d'abord un bloc dans la vue graphique.", IA_EXPLIQUER_BLOC(e.noeud, doc.M))
      BL_NUMEROTER(doc.M)
    autrement
      titre = question
      rep = IA_QUESTION(r.id, r.M, question)
    fincas
  capturer e2
    rep = "Erreur de l'assistant : " + chaine(e2)
  finessayer
  inserer(doc.fil, "### " + titre + car(10) + car(10) + rep)
  doc.mia.valeur = MD(joindre(doc.fil, car(10) + car(10) + "---" + car(10) + car(10)))
  doc.mia:defilera("fin")
  doc.vues.valeur = 5
  STATUT("Prêt")
retourner

&&
&& Vue graphique : disposition et rendu des blocs
&&

procedure ED_DISPOSER(doc)
  doc.boites = {}
  locale y = 0
  locale x = 0
  locale bw = ED_LARGEUR_BLOC()
  si doc.M.entete <> nul
    inserer(doc.boites, {genre = "entete", x = x, y = y, w = bw, h = 64, nd = nul})
    y += 72
  sinon
    inserer(doc.boites, {genre = "entete", x = x, y = y, w = bw, h = 44, nd = nul})
    y += 52
  finsi
  y = ED_DISPOSER_LISTE(doc, doc.M.corps, x, y, bw, 0)
  doc.hauteur = y
retourner

fonction ED_HAUTEUR_SIMPLE(nd)
  locale h = 50
  si #BL_CHIPS(nd) > 0
    h = 62
  finsi
retourner h

fonction ED_DISPOSER_LISTE(doc, liste, x, y, w, prof)
  && les blocs se touchent : le tenon de l'un entre dans l'encoche du suivant
  pour chaque nd dans liste
    si BL_COMPOSE(nd)
      locale b = {genre = "bloc", x = x, y = y, w = w, h = 48, nd = nd, compose = vrai, prof = prof, fentes = {}}
      inserer(doc.boites, b)
      y += 48
      locale k = 0
      pour chaque sl dans BL_SOUS_LISTES(nd)
        k += 1
        si k = 1
          b.premier_lib = sl.lib
        sinon
          && bras intermédiaire du C (SINON, EN CAS D'ERREUR, QUAND …)
          inserer(b.fentes, {lib = sl.lib, y = y, h = 28})
          y += 28
        finsi
        si #sl.liste = 0
          inserer(doc.boites, {genre = "fente", x = x + 28, y = y, w = w - 28, h = 30, nd = nd, cle = sl.cle, liste = sl.liste})
          y += 30
        sinon
          y = ED_DISPOSER_LISTE(doc, sl.liste, x + 28, y, w - 28, prof + 1)
        finsi
      suivant
      b.fin = y
      y += 22
    sinon
      locale h = ED_HAUTEUR_SIMPLE(nd)
      inserer(doc.boites, {genre = "bloc", x = x, y = y, w = w, h = h, nd = nd, compose = faux, prof = prof})
      y += h
    finsi
  suivant
retourner y

fonction ED_SX(doc, x)
retourner ED_PALETTE_L() + 20 + (x - doc.cam.x) * doc.cam.z

fonction ED_SY(doc, y)
retourner (y - doc.cam.y) * doc.cam.z

procedure ED_REDIM(ev)
  locale doc = ED_DE(ev)
  si doc <> nul
    doc.sale = vrai
  finsi
retourner

procedure ED_RENDRE(doc)
  locale t0 = systeme.horloge()
  locale tl = doc.toile
  locale w = tl.largeur
  locale h = tl.hauteur
  si w = nul ou w < 50
    w = 900
    h = 600
  finsi
  si doc.dim_w <> w ou doc.dim_h <> h
    tl:dimensions(w, h)
    doc.dim_w = w
    doc.dim_h = h
  finsi
  doc.W = w
  doc.H = h
  && la disposition ne dépend que du modèle : recalculée seulement après une modification
  si doc.dispo_sale <> faux ou doc.boites = nul
    BL_NUMEROTER(doc.M)
    ED_DISPOSER(doc)
    doc.dispo_sale = faux
  finsi
  locale T = TH()
  locale z = doc.cam.z
  locale S = {"<svg xmlns='http://www.w3.org/2000/svg' width='" + w + "' height='" + h + "' viewBox='0 0 " + w + " " + h + "'>"}
  inserer(S, "<defs><linearGradient id='fonde' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='" + T.fond2 + "'/><stop offset='1' stop-color='" + T.fond1 + "'/></linearGradient></defs>")
  inserer(S, "<rect x='0' y='0' width='" + w + "' height='" + h + "' fill='url(#fonde)'/>")
  && grille de points discrète
  locale pas = 24 * z
  si pas >= 10
    locale l = {}
    locale gx = ED_PALETTE_L() + 20 - (doc.cam.x * z) % pas
    tantque gx < w
      inserer(l, "M" + F1(gx) + " 0V" + h)
      gx += pas
    fintantque
    inserer(S, "<path d='" + joindre(l, "") + "' stroke='" + T.grille + "' stroke-width='1' stroke-opacity='0.35'/>")
  finsi
  && blocs
  pour chaque b dans doc.boites
    ED_DESSINER_BOITE(S, T, doc, b)
  suivant
  && indicateur de dépôt
  si doc.drag <> nul et doc.drag.bouge et doc.drag.cible <> nul
    locale c = doc.drag.cible
    locale yy = ED_SY(doc, sisinon(c.apres, c.b.y + c.b.h + 3, c.b.y - 3))
    inserer(S, "<rect x='" + F1(ED_SX(doc, c.b.x)) + "' y='" + F1(yy - 2) + "' width='" + F1(c.b.w * z) + "' height='4' rx='2' fill='" + T.accent + "'/>")
  finsi
  && fantôme du bloc glissé
  si doc.drag <> nul et doc.drag.bouge
    locale g = sisinon(doc.drag.genre_pal <> nul, doc.drag.genre_pal, sisinon(doc.drag.nd = nul, "SQL", doc.drag.nd.genre))
    locale gx2 = doc.drag.px - 30
    locale gy2 = doc.drag.py - 16
    inserer(S, "<g opacity='0.75'>")
    CA_FORME_BLOC(S, gx2, gy2, 260, 36, COULEUR_BLOC(g), vrai, faux)
    CA_TEXTE(S, gx2 + 14, gy2 + 23, BLOC_TYPE(g).ico + "  " + sisinon(doc.drag.nd = nul, BLOC_TYPE(g).lib, COURT(BL_TITRE(doc.drag.nd), 30)), 13, "#FFFFFF", "start", vrai, 1, faux)
    inserer(S, "</g>")
  finsi
  ED_PALETTE(S, T, doc)
  inserer(S, "</svg>")
  locale t1 = systeme.horloge()
  tl:chargersvg(joindre(S, ""))
  DBG("éditeur : " + arrondi((t1 - t0) * 1000) + " ms SVG + " + arrondi((systeme.horloge() - t1) * 1000) + " ms chargement, " + #S + " éléments")
retourner

procedure ED_DESSINER_BOITE(S, T, doc, b)
  locale z = doc.cam.z
  locale sx = ED_SX(doc, b.x)
  locale sy = ED_SY(doc, b.y)
  locale sw = b.w * z
  locale sh = b.h * z
  locale bas_ = sisinon(b.compose = vrai, ED_SY(doc, b.fin + 22), sy + sh)
  si bas_ < -20 ou sy > doc.H + 20
    retourner
  finsi
  faire cas
  cas b.genre = "entete"
    && bloc « chapeau » : la signature de l'objet
    locale e = doc.M.entete
    locale coul = "#7C3AED"
    locale d = "M" + F1(sx) + " " + F1(sy + sh) + "V" + F1(sy + 18 * z) + "Q" + F1(sx) + " " + F1(sy) + " " + F1(sx + 60 * z) + " " + F1(sy) + ;
               "H" + F1(sx + sw - 14 * z) + "Q" + F1(sx + sw) + " " + F1(sy) + " " + F1(sx + sw) + " " + F1(sy + 14 * z) + "V" + F1(sy + sh) + "Z"
    inserer(S, "<path d='" + d + "' fill='" + coul + "' fill-opacity='0.95'/>")
    locale titre = "Script"
    locale sous = sisinon(doc.M.sous = vrai, "sous-graphe (dossier)", "suite d'instructions")
    si e <> nul
      titre = GENRE_INFO(e.genre).lib + " " + e.nom
      locale ps = {}
      pour chaque p dans sisinon(e.params = nul, {}, e.params)
        inserer(ps, p.nom + " " + p.type + sisinon(p.sortie, " OUT", ""))
      suivant
      pour chaque p dans sisinon(e.sorties = nul, {}, e.sorties)
        inserer(ps, p.nom + " " + p.type + " OUT")
      suivant
      sous = sisinon(#ps = 0, "sans paramètre", joindre(ps, ", "))
    finsi
    CA_TEXTE(S, sx + 16 * z, sy + 26 * z, "▶  " + titre, 15 * z, "#FFFFFF", "start", vrai, 1, faux)
    CA_TEXTE(S, sx + 16 * z, sy + 46 * z, CA_TRONQUER(sous, sw - 30 * z, 11.5 * z), 11.5 * z, "#EDE9FE", "start", faux, 1, vrai)
  cas b.genre = "fente"
    CA_RECT(S, sx + 4 * z, sy + 4 * z, sw - 8 * z, sh - 8 * z, 6 * z, COULEUR_BLOC(b.nd.genre), 0.08, COULEUR_BLOC(b.nd.genre), 0.4, 1)
    CA_TEXTE(S, sx + 14 * z, sy + 19 * z, "déposez des blocs ici", 11 * z, T.texte3, "start", faux, 1, faux)
  autrement
    locale nd = b.nd
    locale info = BLOC_TYPE(nd.genre)
    locale coul = COULEUR_BLOC(nd.genre)
    locale sel = doc.sel = nd.id
    si b.compose
      && le C d'un seul tenant : en-tête, bras intermédiaires, pied, reliés par le montant
      locale parties = {{y = sy, h = sh, w = sw}}
      pour chaque f dans b.fentes
        inserer(parties, {y = ED_SY(doc, f.y), h = f.h * z, w = sw, lib = f.lib})
      suivant
      inserer(parties, {y = ED_SY(doc, b.fin), h = 22 * z, w = sw})
      CA_FORME_C(S, sx, parties, 28 * z, coul, sel)
      pour chaque p dans parties
        si p.lib <> nul
          CA_TEXTE(S, sx + 36 * z, p.y + 19 * z, CA_TRONQUER(p.lib, sw - 50 * z, 11.5 * z), 11.5 * z, "#FFFFFF", "start", vrai, 1, faux)
        finsi
      suivant
      CA_TEXTE(S, sx + 14 * z, sy + 30 * z, info.ico, 15 * z, "#FFFFFF", "start", vrai, 1, faux)
      CA_TEXTE(S, sx + 40 * z, sy + 30 * z, CA_TRONQUER(BL_TITRE(nd), sw - 120 * z, 14 * z), 14 * z, "#FFFFFF", "start", vrai, 1, faux)
      si nd.genre = "CASE" et b.premier_lib <> nul
        CA_TEXTE(S, sx + sw - 30 * z, sy + 30 * z, CA_TRONQUER(b.premier_lib, sw * 0.45, 11 * z), 11 * z, "#FFFFFF", "end", faux, 0.85, faux)
      finsi
      CA_TEXTE(S, sx + sw - 12 * z, sy + 30 * z, "⤢", 13 * z, "#FFFFFF", "end", faux, 0.7, faux)
    sinon
      CA_FORME_BLOC(S, sx, sy, sw, sh, coul, sel, faux)
      CA_TEXTE(S, sx + 14 * z, sy + 30 * z, info.ico, 15 * z, "#FFFFFF", "start", vrai, 1, faux)
      CA_TEXTE(S, sx + 40 * z, sy + 30 * z, CA_TRONQUER(BL_TITRE(nd), sw - 60 * z, 14 * z), 14 * z, "#FFFFFF", "start", vrai, 1, faux)
      && pastilles de paramètres
      locale cx = sx + 40 * z
      pour chaque c dans BL_CHIPS(nd)
        locale lw = (#c.texte * 6.9 + 16) * z
        si cx + lw < sx + sw - 8 * z
          CA_RECT(S, cx, sy + 38 * z, lw, 17 * z, 8.5 * z, "#000000", 0.25, c.coul, 0.9, 1)
          CA_TEXTE(S, cx + 7 * z, sy + 50.5 * z, c.texte, 10.5 * z, "#FFFFFF", "start", faux, 1, faux)
          cx += lw + 5 * z
        finsi
      suivant
    finsi
    && note (commentaire) façon post-it, à droite du bloc
    si nd.comm <> nul et #nd.comm > 0
      locale nx = sx + sw + 18 * z
      locale nt = joindre(nd.comm, " ")
      CA_RECT(S, nx, sy + 2 * z, 230 * z, 40 * z, 6 * z, "#FDE68A", 0.92, "#F59E0B", 0.6, 1)
      inserer(S, "<line x1='" + F1(sx + sw) + "' y1='" + F1(sy + 20 * z) + "' x2='" + F1(nx) + "' y2='" + F1(sy + 20 * z) + "' stroke='#F59E0B' stroke-dasharray='3 3'/>")
      CA_TEXTE(S, nx + 8 * z, sy + 18 * z, CA_TRONQUER(nt, 214 * z, 11 * z), 11 * z, "#78350F", "start", faux, 1, faux)
      si #nt > 34
        CA_TEXTE(S, nx + 8 * z, sy + 33 * z, CA_TRONQUER(souschaine(nt, 35), 214 * z, 11 * z), 11 * z, "#78350F", "start", faux, 1, faux)
      finsi
    finsi
  fincas
  b.sx = sx
  b.sy = sy
  b.sw = sw
  b.sh = sh
retourner

procedure ED_PALETTE(S, T, doc)
  && palette des familles de blocs (à gauche, fixe) : son SVG est gardé tant que la hauteur,
  && le défilement et le thème ne changent pas
  locale cle = doc.H + "|" + doc.pal_defil + "|" + REG.sombre
  si doc.pal_cle = cle et doc.pal_svg <> nul
    inserer(S, doc.pal_svg)
    retourner
  finsi
  locale P = {}
  locale pw = ED_PALETTE_L()
  CA_RECT(P, 0, 0, pw, doc.H, 0, T.carte, 0.94, nul, 1, 0)
  inserer(P, "<line x1='" + pw + "' y1='0' x2='" + pw + "' y2='" + doc.H + "' stroke='" + T.bord + "' stroke-opacity='" + T.bord_op + "'/>")
  doc.palette = {}
  locale y = 12 - doc.pal_defil
  CA_TEXTE(P, 12, y + 12, "PALETTE", 11, T.texte3, "start", vrai, 1, faux)
  y += 24
  pour chaque f dans FAMILLES()
    CA_CERCLE(P, 18, y + 8, 6, f.coul, 1, nul)
    CA_TEXTE(P, 30, y + 12, f.lib, 12, T.texte2, "start", vrai, 1, faux)
    y += 22
    pour chaque g dans f.blocs
      si y > -30 et y < doc.H + 10
        CA_FORME_BLOC(P, 12, y, pw - 24, 26, f.coul, faux, faux)
        CA_TEXTE(P, 22, y + 17.5, BLOC_TYPE(g).ico + "  " + BLOC_TYPE(g).lib, 11.5, "#FFFFFF", "start", vrai, 1, faux)
      finsi
      inserer(doc.palette, {g = g, x = 12, y = y, w = pw - 24, h = 26})
      y += 32
    suivant
    y += 6
  suivant
  doc.pal_hauteur = y + doc.pal_defil
  doc.pal_svg = joindre(P, "")
  doc.pal_cle = cle
  inserer(S, doc.pal_svg)
retourner

&&
&& Souris et clavier de la vue graphique
&&

fonction ED_BOITE_A(doc, px, py)
  && boîte la plus profonde sous le pointeur, d'après la disposition (coordonnées du plan) :
  && indépendant du rendu en cours (les événements peuvent arriver pendant un dessin)
  locale boites = doc.boites
  si boites = nul
    retourner nul
  finsi
  locale wx = doc.cam.x + (px - ED_PALETTE_L() - 20) / doc.cam.z
  locale wy = doc.cam.y + py / doc.cam.z
  locale r = nul
  pour chaque b dans boites
    si wx >= b.x et wx <= b.x + b.w et wy >= b.y et wy <= b.y + b.h
      r = b
    finsi
  suivant
retourner r

fonction ED_PALETTE_A(doc, px, py)
  si px > ED_PALETTE_L()
    retourner nul
  finsi
  pour chaque p dans doc.palette
    si px >= p.x et px <= p.x + p.w et py >= p.y et py <= p.y + p.h
      retourner p
    finsi
  suivant
retourner nul

procedure ED_MOLETTE(ev)
  locale doc = ED_DE(ev)
  si doc <> nul
    EV_SCENE(doc.toile, ev)
  finsi
  si doc = nul ou ev.dy = nul
    retourner
  finsi
  locale px = sisinon(ev.x = nul, 400, ev.x)
  locale m = MODS(ev)
  si px <= ED_PALETTE_L()
    doc.pal_defil = BORNE(doc.pal_defil - ev.dy * 40, 0, max(0, sisinon(doc.pal_hauteur = nul, 0, doc.pal_hauteur) - doc.H + 20))
  sinonsi m.cmd
    locale py = sisinon(ev.y = nul, 300, ev.y)
    locale wx = doc.cam.x + (px - ED_PALETTE_L() - 20) / doc.cam.z
    locale wy = doc.cam.y + py / doc.cam.z
    doc.cam.z = BORNE(doc.cam.z * (1.12 ^ ev.dy), 0.3, 3)
    doc.cam.x = wx - (px - ED_PALETTE_L() - 20) / doc.cam.z
    doc.cam.y = wy - py / doc.cam.z
  sinon
    doc.cam.y = doc.cam.y - ev.dy * 50 / doc.cam.z
  finsi
  doc.sale = vrai
retourner

procedure ED_BAS(ev)
  locale doc = ED_DE(ev)
  si doc <> nul
    EV_SCENE(doc.toile, ev)
  finsi
  si doc = nul
    retourner
  finsi
  doc.toile:focus()
  BL_NUMEROTER(doc.M)
  locale p = ED_PALETTE_A(doc, ev.x, ev.y)
  locale b = sisinon(p = nul, ED_BOITE_A(doc, ev.x, ev.y), nul)
  doc.drag = {x = ev.x, y = ev.y, px = ev.x, py = ev.y, camx = doc.cam.x, camy = doc.cam.y, bouge = faux, ;
              genre_pal = sisinon(p = nul, nul, p.g), nd = sisinon(b = nul ou b.genre <> "bloc", nul, b.nd), cible = nul}
  fen.suivisouris = vrai
retourner

procedure ED_DEPLACE(ev)
  locale doc = ED_DE(ev)
  si doc <> nul
    EV_SCENE(doc.toile, ev)
  finsi
  si doc = nul ou doc.drag = nul
    retourner
  finsi
  locale d = doc.drag
  locale dx = ev.x - d.x
  locale dy = ev.y - d.y
  si abs(dx) + abs(dy) > 5
    d.bouge = vrai
  finsi
  si non d.bouge
    retourner
  finsi
  d.px = ev.x
  d.py = ev.y
  si d.genre_pal = nul et d.nd = nul
    && déplacement du plan de travail
    doc.cam.x = d.camx - dx / doc.cam.z
    doc.cam.y = d.camy - dy / doc.cam.z
  sinon
    && cible de dépôt : la boîte sous le pointeur (avant / après selon la moitié)
    locale b = ED_BOITE_A(doc, ev.x, ev.y)
    si b <> nul et (b.genre = "bloc" ou b.genre = "fente")
      d.cible = {b = b, apres = ev.y > ED_SY(doc, b.y + b.h / 2)}
    sinon
      d.cible = nul
    finsi
  finsi
  doc.sale = vrai
retourner

procedure ED_HAUT(ev)
  locale doc = ED_DE(ev)
  si doc <> nul
    EV_SCENE(doc.toile, ev)
  finsi
  fen.suivisouris = faux
  si doc = nul ou doc.drag = nul
    retourner
  finsi
  locale d = doc.drag
  doc.drag = nul
  && les déplacements peuvent arriver dans le désordre : la position finale fait foi
  si d.bouge
    si d.genre_pal = nul et d.nd = nul
      doc.cam.x = d.camx - (ev.x - d.x) / doc.cam.z
      doc.cam.y = d.camy - (ev.y - d.y) / doc.cam.z
      doc.sale = vrai
      retourner
    finsi
    locale bf = ED_BOITE_A(doc, ev.x, ev.y)
    si bf <> nul et (bf.genre = "bloc" ou bf.genre = "fente")
      d.cible = {b = bf, apres = ev.y > ED_SY(doc, bf.y + bf.h / 2)}
    sinon
      d.cible = nul
    finsi
  finsi
  BL_NUMEROTER(doc.M)
  si non d.bouge
    && clic : palette -> ajout après la sélection ; bloc -> sélection
    si d.genre_pal <> nul
      locale nv = BL_NOUVEAU(d.genre_pal, doc.M.dialecte)
      BL_INSERER_APRES(doc.M, doc.sel, nv)
      doc.sel = nv.id
      ED_MODELE_CHANGE(doc)
      retourner
    finsi
    doc.sel = sisinon(d.nd = nul, nul, d.nd.id)
    ED_INSPECTER(doc)
    doc.sale = vrai
    retourner
  finsi
  && dépôt sur la palette : suppression
  si ev.x <= ED_PALETTE_L() et d.nd <> nul
    BL_SUPPRIMER(doc.M, d.nd.id)
    doc.sel = nul
    ED_MODELE_CHANGE(doc)
    STATUT("Bloc supprimé.")
    retourner
  finsi
  si d.cible = nul
    doc.sale = vrai
    retourner
  finsi
  locale c = d.cible
  locale nd = d.nd
  si d.genre_pal <> nul
    nd = BL_NOUVEAU(d.genre_pal, doc.M.dialecte)
  finsi
  si c.b.genre = "fente"
    && sous-liste vide d'un bloc composé
    si d.nd <> nul
      locale e = doc.M.index[chaine(d.nd.id)]
      retirer(e.liste, e.pos)
    finsi
    inserer(c.b.liste, nd)
  sinonsi d.nd <> nul
    BL_DEPLACER_VERS(doc.M, d.nd.id, c.b.nd.id, c.apres)
  sinon
    locale ec = doc.M.index[chaine(c.b.nd.id)]
    inserer(ec.liste, nd, ec.pos + sisinon(c.apres, 1, 0))
  finsi
  BL_NUMEROTER(doc.M)
  doc.sel = nd.id
  ED_MODELE_CHANGE(doc)
retourner

procedure ED_DOUBLE(ev)
  locale doc = ED_DE(ev)
  si doc <> nul
    EV_SCENE(doc.toile, ev)
  finsi
  si doc = nul
    retourner
  finsi
  BL_NUMEROTER(doc.M)
  locale b = ED_BOITE_A(doc, ev.x, ev.y)
  si b <> nul et b.genre = "bloc"
    ED_OUVRIR_BLOC(doc, b.nd.id)
  finsi
retourner

procedure ED_CLAVIER(ev)
  locale doc = ED_DE(ev)
  si doc = nul
    retourner
  finsi
  locale K = TOUCHES()
  locale t = ev.touche
  faire cas
  cas t = K.suppr ou t = K.retour
    ED_SUPPRIMER(nul)
  cas t = K.haut
    doc.cam.y -= 60
    doc.sale = vrai
  cas t = K.bas
    doc.cam.y += 60
    doc.sale = vrai
  cas t = K.entree
    si doc.sel <> nul
      ED_OUVRIR_BLOC(doc, doc.sel)
    finsi
  fincas
retourner
