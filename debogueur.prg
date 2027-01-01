&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : débogueur T-SQL pas à pas (serveur SQL en Nim seulement).
&&
&& Le script s'exécute dans sa propre session ; la session de service la pilote par les procédures
&& sp_debug_attacher, sp_debug_point, sp_debug_commande, sp_debug_etat, sp_debug_source et sp_debug_evaluer.
&& DG.doc : script débogué ; DG.pause : arrêté ; DG.niveau : cadre affiché (0 : le plus profond).

procedure DG_INIT()
  globale DG
  DG = {doc = nul, pause = faux, seq = 0, niveau = 0, etat = {}, pile = {}, vars = {}, tabs = {}, flux = {}, points = {}, prec = {}, espions = {}, affiche = nul, sonde = 0}
retourner

procedure DG_CREER(page)
  locale b = page:ajouter(ui.rangee())
  b.ancrage = "haut"
  b.marge = 2
  b.espacement = 3
  OUTIL(b, "▶ Continuer", @DG_CONTINUER_EV, "Jusqu'au prochain point d'arrêt (F5)")
  OUTIL(b, "⏸ Interrompre", @DG_PAUSE_EV, "Arrêter une exécution en cours (Alt+P)")
  OUTIL(b, "■ Arrêter", @DG_ARRETER_EV, "Terminer le débogage (Maj+F5)")
  ESPACE_BARRE(b)
  OUTIL(b, "Évaluer…", @DG_EVALUER_EV, "Expression, requête ou SET exécutés dans la session arrêtée (Alt+E)")
  OUTIL(b, "+ Espion…", @DG_ESPION_EV, "Expression recalculée à chaque arrêt (Alt+W)")
  OUTIL(b, "Modifier…", @DG_MODIFIER_EV, "Changer la valeur de la variable choisie (double-clic)")
  ESPACE_BARRE(b)
  OUTIL(b, "● Point", @DG_POINT_EV, "Poser ou retirer un point d'arrêt sur la ligne du curseur (F9)")
  OUTIL(b, "◐ Condition…", @DG_CONDITION_EV, "Condition du point d'arrêt de la ligne (Maj+F9)")
  DG.lbl = b:ajouter(ui.etiquette("Alt+F5 démarre le débogage du script ; F9 pose un point d'arrêt."))
  DG.lbl.poids = 1
  DG.lbl.couleur = "#FBBF24"
  locale s = page:ajouter(ui.separateur{vertical = vrai, position = 0.36})
  s.ancrage = "centre"
  DG.gvars = s:ajouter(ui.grille())
  DG_COLONNES(DG.gvars, {{"nom", "Variable", 140}, {"val", "Valeur", 170}, {"type", "Type", 130}, {"ch", "", 24}})
  DG.gvars:ajouterformat("ch", "=", "●", {texte = "#FBBF24", ligneentiere = vrai})
  DG.gvars.surselection = @DG_VAR_CHOIX
  DG.gvars.surdoubleclic = @DG_MODIFIER_EV
  locale s2 = s:ajouter(ui.separateur{vertical = vrai, position = 0.42})
  locale s3 = s2:ajouter(ui.separateur{vertical = faux, position = 0.58})
  DG.gpile = s3:ajouter(ui.grille())
  DG_COLONNES(DG.gpile, {{"mod", "Pile d'appels", 140}, {"lig", "Lig.", 62}, {"ins", "Instruction", 260}})
  DG.gpile.surdoubleclic = @DG_PILE_EV
  DG.gpts = s3:ajouter(ui.grille())
  DG_COLONNES(DG.gpts, {{"mod", "Point d'arrêt", 160}, {"lig", "Lig.", 62}, {"cond", "Condition", 220}})
  DG.gflux = s2:ajouter(ui.grille())
  DG_COLONNES(DG.gflux, {{"lig", "Lig.", 62}, {"ins", "Flux : instruction terminée", 330}, {"lues", "Lues", 65}, {"tou", "Touchées", 75}, {"ms", "ms", 65}, {"mod", "Module", 130}})
retourner

procedure DG_COLONNES(g, l)
  pour chaque c dans l
    g:ajoutercolonne{nom = c[1], titre = c[2], largeur = c[3]}
  suivant
retourner

&&
&& Commandes
&&

procedure DG_DEMARRER_EV(ev)
  si non SV_PRET()
    retourner
  finsi
  si non SV.nim
    SV_DIRE("Le débogueur demande le serveur SQL en Nim : SQL Server n'offre pas ce protocole.")
    retourner
  finsi
  si DG.doc <> nul et DG.doc.debug
    SV_DIRE("Un débogage est déjà en cours.")
    retourner
  finsi
  SV_EXECUTER(vrai)
retourner

procedure DG_PAS_EV(ev)
  DG_CMD("pas")
retourner

procedure DG_ENTRER_EV(ev)
  DG_CMD("entrer")
retourner

procedure DG_SORTIR_EV(ev)
  DG_CMD("sortir")
retourner

procedure DG_CONTINUER_EV(ev)
  DG_CMD("continuer")
retourner

procedure DG_PAUSE_EV(ev)
  DG_CMD("pause")
retourner

procedure DG_ARRETER_EV(ev)
  DG_ARRETER()
retourner

procedure DG_ARRETER()
  si DG.doc = nul ou non DG.doc.debug
    SV_DIRE("Aucun débogage en cours.")
    retourner
  finsi
  DG.doc.file = {}
  DG.pause = faux
  DG_LIGNE(nul, nul)
  essayer
    SV_Q("exec sp_debug_commande " + DG.doc.spid + ", 'arreter'", nul)
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

procedure DG_CMD(c)
  si DG.doc = nul ou non DG.doc.debug
    SV_DIRE("Aucun débogage en cours (Alt+F5 pour démarrer).")
    retourner
  finsi
  essayer
    si c = "pause"
      SV_Q("exec sp_debug_commande " + DG.doc.spid + ", 'pause'", nul)
      retourner
    finsi
    si non DG.pause
      SV_DIRE("La session s'exécute (Alt+P pour l'interrompre).")
      retourner
    finsi
    DG_LIGNE(nul, nul)
    SV_Q("exec sp_debug_commande " + DG.doc.spid + ", " + LT(c), nul)
    DG.pause = faux
    DG.lbl.valeur = "en cours…"
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

procedure DG_ATTACHER(d)
  && appelé quand la session du script est prête, avant le premier lot
  SV_Q("exec sp_debug_attacher " + d.spid, nul)
  DG.doc = d
  DG.pause = faux
  DG.seq = 0
  DG.niveau = 0
  DG.flux = {}
  DG.prec = {}
  DG.vars = {}
  DG.pile = {}
  DG.points = {}
  DG_AFFICHER()
  SV.bas.valeur = 5
  DG.lbl.valeur = "en cours…"
  DG_POSER_POINTS(d, d.file[1], vrai)
retourner

fonction DG_LIGNES_POINTS(d)
  locale r = {}
  pour chaque x dans sisinon(SV.ed:pointsarret(d.uid) = nul, {}, SV.ed:pointsarret(d.uid))
    inserer(r, valeur(chaine(x)))
  suivant
retourner r

procedure DG_POSER_POINTS(d, lot, premier)
  && points du lot, relatifs à sa première ligne ; au départ, ceux des modules écrits dans les onglets
  locale sp = d.spid
  SV_Q("exec sp_debug_point " + sp + ", ''", nul)
  pour chaque x dans SV.docs
    locale pts = DG_LIGNES_POINTS(x)
    si #pts > 0
      si x.module <> nul
        pour chaque p dans pts
          SV_Q("exec sp_debug_point " + sp + ", " + LT(x.module) + ", " + p + ", " + LT(DG_COND(x, p)), nul)
        suivant
      sinon
        pour chaque q dans SV_LOTS(SV.ed:texte(x.uid), 0)
          locale m = SV_MODULE_DE(q.sql)
          si m <> nul
            pour chaque p dans pts
              si p >= q.ligne et p < q.ligne + q.lignes
                SV_Q("exec sp_debug_point " + sp + ", " + LT(m.nom) + ", " + (p - q.ligne + 1) + ", " + LT(DG_COND(x, p)), nul)
              finsi
            suivant
          finsi
        suivant
      finsi
    finsi
  suivant
  si SV_MODULE_DE(lot.sql) = nul
    pour chaque p dans DG_LIGNES_POINTS(d)
      si p >= lot.ligne et p < lot.ligne + lot.lignes
        SV_Q("exec sp_debug_point " + sp + ", '', " + (p - lot.ligne + 1) + ", " + LT(DG_COND(d, p)), nul)
      finsi
    suivant
  finsi
retourner

fonction DG_COND(d, ligne_)
  locale c = d.conds[chaine(ligne_)]
retourner sisinon(c = nul, "", c)

procedure DG_POINTS_CHANGES(uid)
  && F9 pendant une séance : effet immédiat
  locale d = SV_DOC_DE(uid)
  si d = nul ou DG.doc = nul ou non DG.doc.debug
    retourner
  finsi
  essayer
    DG_POSER_POINTS(DG.doc, DG.doc.lot, vrai)
    locale r = SV_Q("exec sp_debug_etat " + DG.doc.spid + ", 0, " + DG.seq, nul)
    si #r >= 6
      DG.points = r[6].l
      DG_AFFICHER()
    finsi
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

procedure DG_POINT_EV(ev)
  si SV_DOC() <> nul
    SV.ed:basculerpointarret()
  finsi
retourner

procedure DG_CONDITION_EV(ev)
  locale d = SV_DOC()
  si d = nul
    retourner
  finsi
  locale l = SV.ed:curseur().ligne
  locale c = ui.demander("Condition du point d'arrêt ligne " + l + " (exemple : @i = 10 ; vide : toujours)", DG_COND(d, l))
  si c = nul
    retourner
  finsi
  d.conds[chaine(l)] = rogner(c)
  locale pose = faux
  pour chaque p dans DG_LIGNES_POINTS(d)
    si p = l
      pose = vrai
    finsi
  suivant
  si non pose
    SV.ed:aller(l, 1, d.uid)
    SV.ed:basculerpointarret()
  finsi
  DG_POINTS_CHANGES(d.uid)
  SV_DIRE("Point d'arrêt ligne " + l + sisinon(rogner(c) = "", "", " si " + rogner(c)))
retourner

&&
&& État de la session déboguée
&&

procedure DG_SONDER(attente)
  && lit l'état ; en pause : variables, pile, flux et ligne en cours
  si systeme.horloge() - DG.sonde < 0.08 et attente = 0
    retourner
  finsi
  DG.sonde = systeme.horloge()
  si DG.doc = nul ou non DG.doc.debug ou DG.doc.spid = nul
    retourner
  finsi
  locale r = SV_Q("exec sp_debug_etat " + DG.doc.spid + ", " + attente + ", " + DG.seq, nul)
  si #r < 6
    retourner
  finsi
  locale st = {}
  pour j = 1 a #r[1].cols
    st[r[1].cols[j].nom] = sisinon(#r[1].l = 0, "", r[1].l[1][j])
  suivant
  DG.etat = st
  pour chaque x dans r[4].l
    DG.seq = max(DG.seq, entier(valeur(x[1])))
    inserer(DG.flux, {x[4], repliquer("  ", min(6, entier(valeur(x[2])))) + sisinon(x[8] <> "0", "✗ ", "") + COURT(SV_VUE(rogner(x[5])), 200), x[6], sisinon(x[7] = NUL0, "", x[7]), x[9], x[3]})
  suivant
  tantque #DG.flux > 2000
    retirer(DG.flux, 1)
  fintantque
  DG.points = r[6].l
  si st["Etat"] <> "pause"
    si #r[4].l > 0
      DG_AFFICHER()
    finsi
    retourner
  finsi
  DG.pile = r[2].l
  DG.vars = r[3].l
  DG.tabs = r[5].l
  DG.niveau = 0
  DG_CADRE()
  DG.pause = vrai
  DG_AFFICHER()
  locale m = sisinon(st["Erreur"] <> "" et st["Erreur"] <> NUL0, "✗ " + st["Erreur"], "en pause : " + st["Motif"]) + " — " + DG.pile[1][2] + ", ligne " + DG.pile[1][3]
  DG.lbl.valeur = COURT(m, 120)
  SV_DIRE(m)
retourner

procedure DG_LIGNE(uid, ligne_)
  && repère d'exécution : un seul à la fois
  essayer
    si DG.affiche <> nul
      SV.ed:lignexecution(nul, DG.affiche)
    finsi
    DG.affiche = uid
    si uid <> nul
      SV.ed:activer(uid)
      SV.ed:lignexecution(ligne_, uid)
      SV.ed:aller(ligne_, 1, uid)
    finsi
  capturer e
  finessayer
retourner

procedure DG_CADRE()
  && montre la source du cadre choisi et place le repère
  locale p = DG.pile[DG.niveau + 1]
  locale m = p[2]
  locale ln = entier(valeur(p[3]))
  si m = "(lot)"
    DG_LIGNE(DG.doc.uid, DG.doc.lot.ligne + ln - 1)
    retourner
  finsi
  locale s = remplacertexte(SV_L("exec sp_debug_source " + DG.doc.spid + ", " + DG.niveau, nul)[1][2], car(13), "")
  locale t = nul
  pour chaque x dans SV.docs
    si x.module = m
      t = x
    finsi
  suivant
  si t = nul
    locale prec = SV.ed:actif()
    t = SV_NOUVEAU(m, s, DG.doc.base)
    t.module = m
    t.lect = vrai
    SV.ed:lecture(vrai, t.uid)
  sinonsi m = "(SQL dynamique)"
    SV.ed:lecture(faux, t.uid)
    SV.ed:fixertexte(s, t.uid, vrai)
    SV.ed:lecture(vrai, t.uid)
  finsi
  DG_LIGNE(t.uid, ln)
retourner

fonction DG_EVALUER(sql)
retourner SV_Q("exec sp_debug_evaluer " + DG.doc.spid + ", " + LT(sql) + ", " + DG.niveau, nul)

procedure DG_AFFICHER()
  && les quatre grilles du volet
  locale v = {}
  locale now = {}
  si DG.pause
    pour chaque w dans DG.espions
      locale x = ""
      essayer
        locale r = DG_EVALUER(w)
        x = sisinon(#r > 0 et #r[1].l > 0, SV_VUE(r[1].l[1][1]), "(vide)")
      capturer e
        x = "! " + e
      finessayer
      inserer(v, {"= " + w, x, "espion", ""})
    suivant
    pour chaque r dans DG.vars
      si r[1] = chaine(DG.niveau)
        now[r[2]] = r[4]
        inserer(v, {r[2], SV_VUE(r[4]), r[3], sisinon(DG.prec[r[2]] <> nul et DG.prec[r[2]] <> r[4], "●", "")})
      finsi
    suivant
    pour chaque t dans DG.tabs
      si t[1] = chaine(DG.niveau)
        inserer(v, {t[2], t[3] + " ligne(s)", "table temporaire : " + t[4], ""})
      finsi
    suivant
    pour chaque s dans {{"@@rowcount", "LignesTouchees"}, {"@@error", "DerniereErreur"}, {"@@trancount", "Transactions"}, {"@@fetch_status", "EtatCurseur"}}
      locale y = DG.etat[s[2]]
      inserer(v, {s[1], sisinon(y = nul, "", SV_VUE(y)), "système", ""})
    suivant
    DG.prec = now
  finsi
  DG.lvars = v
  DG.gvars:remplacerlignes(v)
  locale p = {}
  pour i = 1 a #DG.pile
    inserer(p, {sisinon(i = DG.niveau + 1, "➤ ", "") + DG.pile[i][2], DG.pile[i][3], COURT(SV_VUE(DG.pile[i][4]), 200)})
  suivant
  DG.gpile:remplacerlignes(p)
  locale q = {}
  pour chaque x dans DG.points
    inserer(q, {sisinon(x[1] = NUL0 ou x[1] = "", "(lot)", x[1]), x[2], sisinon(x[3] = nul ou x[3] = NUL0, "", x[3])})
  suivant
  DG.gpts:remplacerlignes(q)
  DG.gflux:remplacerlignes(DG.flux)
  essayer
    si #DG.flux > 0
      DG.gflux:selectionner(#DG.flux)
    finsi
  capturer e
  finessayer
retourner

procedure DG_PILE_EV(ev)
  si non DG.pause ou ev.index = nul ou ev.index < 1 ou DG.pile[ev.index] = nul
    retourner
  finsi
  DG.niveau = ev.index - 1
  DG.prec = {}
  essayer
    DG_CADRE()
    DG_AFFICHER()
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

procedure DG_VAR_CHOIX(ev)
  DG.choix = ev.index
retourner

procedure DG_MODIFIER_EV(ev)
  si ev <> nul et ev.genre = "doubleclic" et ev.index <> nul et ev.index > 0
    DG.choix = ev.index
  finsi
  si non DG.pause ou DG.choix = nul ou DG.lvars = nul ou DG.lvars[DG.choix] = nul
    SV_DIRE("Choisissez une variable pendant une pause.")
    retourner
  finsi
  locale x = DG.lvars[DG.choix]
  si x[3] = "espion"
    && un espion se retire
    locale g = {}
    pour chaque w dans DG.espions
      si "= " + w <> x[1]
        inserer(g, w)
      finsi
    suivant
    DG.espions = g
    DG_AFFICHER()
    retourner
  finsi
  si non commencepar(x[1], "@") ou commencepar(x[1], "@@")
    retourner
  finsi
  locale brut = ""
  pour chaque r dans DG.vars
    si r[1] = chaine(DG.niveau) et r[2] = x[1]
      brut = r[4]
    finsi
  suivant
  locale texte_ = contient(x[3], "char") ou contient(x[3], "date") ou contient(x[3], "time")
  locale n = ui.demander("Nouvelle valeur de " + x[1] + " (expression SQL)", sisinon(brut = NUL0, "null", sisinon(texte_, LT(brut), brut)))
  si n = nul ou rogner(n) = ""
    retourner
  finsi
  essayer
    DG_EVALUER("set " + x[1] + " = " + n)
    DG_RELIRE()
    SV_DIRE(x[1] + " modifiée.")
  capturer e
    SV_DIRE(SV_MSG(e))
    ui.alerte(SV_MSG(e), "attention", "Modifier une variable")
  finessayer
retourner

procedure DG_RELIRE()
  && relit variables et tables sans perdre le cadre affiché
  locale niv = DG.niveau
  DG_SONDER(1)
  si niv > 0 et niv < #DG.pile
    DG.niveau = niv
    DG_CADRE()
    DG_AFFICHER()
  finsi
retourner

procedure DG_ESPION_EV(ev)
  locale sel = sisinon(SV_DOC() = nul, "", SV.ed:selection())
  locale e = ui.demander("Expression à surveiller (double-clic dessus pour la retirer)", sisinon(sel = nul ou contient(sel, car(10)), "", sel))
  si e <> nul et rogner(e) <> ""
    inserer(DG.espions, rogner(e))
    DG_AFFICHER()
  finsi
retourner

procedure DG_EVALUER_EV(ev)
  si DG.doc = nul ou non DG.pause
    SV_DIRE("L'évaluation demande une session en pause.")
    retourner
  finsi
  locale sel = SV.ed:selection()
  locale t = ui.demander("Évaluer (expression, requête ou SET @x = …)", sisinon(sel = nul ou contient(sel, car(10)), "", sel))
  si t = nul ou rogner(t) = ""
    retourner
  finsi
  essayer
    locale r = DG_EVALUER(t)
    si #r = 0
      SV_DIRE("Exécuté.")
      DG_RELIRE()
    sinonsi #r[1].l = 1 et #r[1].cols = 1
      SV_DIRE(t + " = " + SV_VUE(r[1].l[1][1]))
      DG.lbl.valeur = COURT(t + " = " + SV_VUE(r[1].l[1][1]), 120)
    sinon
      locale f = ui.fenetre{titre = COURT(t, 80), largeur = 900, hauteur = 480, parent = fen, sombre = REG.sombre, disposition = "bordure"}
      SV_GRILLE(f, r[1], 2000)
    finsi
  capturer e
    SV_DIRE(SV_MSG(e))
    ui.alerte(SV_MSG(e), "attention", "Évaluer")
  finessayer
retourner

procedure DG_FIN(d)
  && fin de la séance : la session se détache, les sources ouvertes par le débogueur se ferment
  d.debug = faux
  DG.pause = faux
  DG_LIGNE(nul, nul)
  essayer
    si d.fil <> nul
      SV_Q("exec sp_debug_commande " + d.spid + ", 'detacher'", nul)
    finsi
  capturer e
  finessayer
  DG.doc = nul
  DG.pile = {}
  DG.vars = {}
  DG_AFFICHER()
  DG.lbl.valeur = "Séance terminée. Alt+F5 pour recommencer."
  locale garde = {}
  pour chaque x dans SV.docs
    si x.lect et #DG_LIGNES_POINTS(x) = 0
      SV.ed:fermer(x.uid)
    sinon
      inserer(garde, x)
    finsi
  suivant
  SV.docs = garde
  SV.ed:activer(d.uid)
retourner
