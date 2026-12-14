&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : documentation générée et schéma fonctionnel.
&&
&&   DOC_CONTENEUR    fiche Markdown d'un module, sous-module ou de l'entreprise
&&   DOC_EXPORTER     dossier Markdown complet : index, un fichier par module et par objet,
&&                    analyses, schéma fonctionnel (lisible dans tout éditeur ou wiki)
&&   SF_*             onglet « Schéma fonctionnel » : chaque processus métier (point d'entrée →
&&                    routines → données) sur une ligne, regroupé par module

fonction DOC_CONTENEUR(nd)
  locale st = ST_STATS(nd)
  locale L = {"# " + GENRE_INFO(nd.genre).ico + " " + nd.nom, "", "> " + GENRE_INFO(nd.genre).lib + " · " + st.objets + " objets" + ;
              sisinon(st.alertes > 0, " · " + st.alertes + " avec alertes", ""), ""}
  inserer(L, "## Composition")
  pour chaque g, n dans st.genres
    inserer(L, "- **" + GENRE_INFO(g).lib + "** : " + n)
  suivant
  inserer(L, "")
  si #nd.enfants > 0 et EST_CONTENEUR(nd.enfants[1].genre) et nd.enfants[1].genre <> "PAQUETAGE"
    inserer(L, "## " + sisinon(nd.genre = "ENTREPRISE", "Modules", "Sous-modules"))
    pour chaque e dans nd.enfants
      locale s2 = ST_STATS(e)
      inserer(L, "- [" + e.nom + "](noeud:" + e.id + ") — " + s2.objets + " objets")
    suivant
    inserer(L, "")
  finsi
  && flux entrants et sortants du conteneur (liens qui franchissent sa frontière)
  locale dedans = {}
  DOC_DESCENDANTS(nd, dedans)
  locale vers = {}
  locale depuis = {}
  pour chaque lk dans STU.liens
    locale a = dedans[chaine(lk.de)] <> nul
    locale b = dedans[chaine(lk.vers)] <> nul
    si a et non b
      locale c = ST_NOEUD(lk.vers)
      si c <> nul
        locale m = sisinon(c.module = nul, c.nom, c.module)
        vers[m] = sisinon(vers[m] = nul, 0, vers[m]) + 1
      finsi
    sinonsi b et non a
      locale c = ST_NOEUD(lk.de)
      si c <> nul
        locale m = sisinon(c.module = nul, c.nom, c.module)
        depuis[m] = sisinon(depuis[m] = nul, 0, depuis[m]) + 1
      finsi
    finsi
  suivant
  si nd.genre <> "ENTREPRISE"
    inserer(L, "## Flux")
    pour chaque m, n dans vers
      inserer(L, "- vers **" + m + "** : " + n + " lien(s)")
    suivant
    pour chaque m, n dans depuis
      inserer(L, "- depuis **" + m + "** : " + n + " lien(s)")
    suivant
    si nbelements(vers) = 0 et nbelements(depuis) = 0
      inserer(L, "Aucun flux avec le reste du patrimoine.")
    finsi
    inserer(L, "")
  finsi
  locale cs = {}
  pour chaque k, v dans dedans
    pour chaque c dans requete("select c.message, n.nom from constats c join noeuds n on n.id = c.noeud where c.noeud = ? and c.niveau <> 'info'", valeur(k))
      inserer(cs, "- **" + c.nom + "** : " + c.message)
    suivant
  suivant
  si #cs > 0
    inserer(L, "## Alertes")
    pour i = 1 a min(#cs, 40)
      inserer(L, cs[i])
    suivant
  finsi
retourner joindre(L, car(10))

procedure DOC_DESCENDANTS(nd, t)
  pour chaque e dans nd.enfants
    t[chaine(e.id)] = vrai
    DOC_DESCENDANTS(e, t)
  suivant
retourner

fonction DOC_NOM_FICHIER(s)
  locale r = ""
  pour chaque c dans caracteres(IA_SANS_ACCENT(s))
    si (c >= "a" et c <= "z") ou (c >= "0" et c <= "9") ou c = "_" ou c = "-"
      r = r + c
    sinonsi (c >= "A" et c <= "Z")
      r = r + minuscule(c)
    sinon
      r = r + "_"
    finsi
  suivant
retourner r

procedure DOC_EXPORTER(dossier_)
  fichier.creerdossier(dossier_)
  fichier.creerdossier(fichier.joindre(dossier_, "objets"))
  locale r = STU.racine
  si r = nul
    retourner
  finsi
  locale idx = {"# Documentation — " + r.nom, "", "*Générée par SQL Studio le " + date() + ".*", "", DOC_CONTENEUR(r), "", ;
                "## Sommaire", "", "- [Analyses du patrimoine](analyses.md)", "- [Schéma fonctionnel](schema_fonctionnel.md)"}
  locale n = 0
  pour chaque m dans r.enfants
    locale fm = "module_" + DOC_NOM_FICHIER(m.nom) + ".md"
    inserer(idx, "- [Module " + m.nom + "](" + fm + ")")
    locale lm = {DOC_CONTENEUR(m), ""}
    pour chaque s dans m.enfants
      inserer(lm, "## " + s.nom)
      pour chaque o dans s.enfants
        locale fo = "objets/" + DOC_NOM_FICHIER(o.nom) + "_" + o.id + ".md"
        inserer(lm, "- " + GENRE_INFO(o.genre).ico + " [" + o.nom + "](" + fo + ") — " + GENRE_INFO(o.genre).lib)
        locale md = valeursql("select doc from noeuds where id = ?", o.id)
        si md = nul ou md = ""
          locale MO = sisinon(o.a_code, ST_MODELE(o.id), nul)
          md = IA_DOCUMENTER_REGLES(o.id, MO)
        finsi
        fichier.ecrire(fichier.joindre(dossier_, fo), md)
        n += 1
        pour chaque sous dans o.enfants
          locale fs = "objets/" + DOC_NOM_FICHIER(sous.nom) + "_" + sous.id + ".md"
          fichier.ecrire(fichier.joindre(dossier_, fs), IA_DOCUMENTER_REGLES(sous.id, sisinon(sous.a_code, ST_MODELE(sous.id), nul)))
          inserer(lm, "  - [" + sous.nom + "](" + fs + ")")
          n += 1
        suivant
      suivant
      inserer(lm, "")
    suivant
    fichier.ecrire(fichier.joindre(dossier_, fm), remplacertexte(joindre(lm, car(10)), "](noeud:", "](#noeud-"))
  suivant
  fichier.ecrire(fichier.joindre(dossier_, "index.md"), remplacertexte(joindre(idx, car(10)), "](noeud:", "](#noeud-"))
  fichier.ecrire(fichier.joindre(dossier_, "analyses.md"), remplacertexte(AN_RAPPORT(), "](noeud:", "](#noeud-"))
  fichier.ecrire(fichier.joindre(dossier_, "schema_fonctionnel.md"), SF_MARKDOWN())
  STATUT("Documentation exportée : " + n + " objets dans " + dossier_)
retourner

fonction IA_DOCUMENTER_REGLES(id, M)
  && documentation par le moteur intégré seulement (export en masse : pas d'appel au modèle)
  locale ancien = REG.ia_moteur
  REG.ia_moteur = "regles"
  locale r = ""
  essayer
    r = IA_DOCUMENTER(id, M)
  capturer e
    r = "# " + sisinon(ST_NOEUD(id) = nul, "?", ST_NOEUD(id).nom) + car(10) + car(10) + "Documentation impossible : " + e
  finessayer
  REG.ia_moteur = ancien
retourner r

fonction SF_MARKDOWN()
  locale L = {"# Schéma fonctionnel", "", "Chaque processus part d'un point d'entrée (API, job, flux ETL, connecteur) et suit les appels jusqu'aux données.", ""}
  locale mod_ = nul
  pour chaque p dans AN_PROCESSUS()
    si p.entree.module <> mod_
      mod_ = p.entree.module
      inserer(L, "## " + sisinon(mod_ = nul, "?", mod_))
    finsi
    inserer(L, IA_PROCESSUS_TEXTE(p))
  suivant
retourner joindre(L, car(10))

&&
&& Onglet « Schéma fonctionnel »
&&

procedure SF_CREER(page)
  SF = {toile = nul, defil = 0, sale = vrai, vis = {}, processus = {}, dim_w = 0, dim_h = 0}
  locale barre = page:ajouter(ui.rangee())
  barre.ancrage = "haut"
  barre.marge = 4
  locale t = barre:ajouter(ui.etiquette("Processus métier : point d'entrée → routines → données lues (bleu) et écrites (rouge)"))
  t.poids = 1
  t.couleur = "#94A3B8"
  OUTIL(barre, "↻ Recalculer", @SF_RECALCULER, "Recalculer les processus")
  OUTIL(barre, "Exporter (Markdown)…", @SF_EXPORTER, "Enregistrer le schéma fonctionnel en Markdown")
  SF.toile = page:ajouter(ui.toile{mode = "lecture"})
  SF.toile.ancrage = "centre"
  SF.toile.surmolette = @SF_MOLETTE
  SF.toile.surboutonhaut = @SF_CLIC
  SF.toile.surdoubleclic = @SF_DOUBLE
  SF.toile.surredimension = @SF_REDIM
retourner

procedure SF_RECALCULER(ev)
  SF.processus = AN_PROCESSUS()
  SF.calcule = vrai
  SF.sale = vrai
  SF_RENDRE()
retourner

procedure SF_REDIM(ev)
  SF.sale = vrai
  SF_RENDRE()
retourner

procedure SF_MOLETTE(ev)
  SF.defil = max(0, SF.defil - sisinon(ev.dy = nul, 0, ev.dy) * 60)
  SF_RENDRE()
retourner

procedure SF_EXPORTER(ev)
  locale p = ui.enregistrerfichier{titre = "Schéma fonctionnel", nom = "schema_fonctionnel.md", filtre = "Markdown|*.md"}
  si p <> nul
    fichier.ecrire(p, SF_MARKDOWN())
    STATUT("Schéma fonctionnel exporté : " + p)
  finsi
retourner

procedure SF_RENDRE()
  si SF = nul ou SF.toile = nul
    retourner
  finsi
  si SF.calcule <> vrai
    SF.processus = AN_PROCESSUS()
    SF.calcule = vrai
  finsi
  locale tl = SF.toile
  locale w = tl.largeur
  locale h = tl.hauteur
  si w = nul ou w < 50
    w = 1000
    h = 700
  finsi
  si SF.dim_w <> w ou SF.dim_h <> h
    tl:dimensions(w, h)
    SF.dim_w = w
    SF.dim_h = h
  finsi
  locale T = TH()
  locale S = {"<svg xmlns='http://www.w3.org/2000/svg' width='" + w + "' height='" + h + "' viewBox='0 0 " + w + " " + h + "'>"}
  inserer(S, "<rect x='0' y='0' width='" + w + "' height='" + h + "' fill='" + T.fond1 + "'/>")
  SF.vis = {}
  locale y = 16 - SF.defil
  locale mod_ = "§"
  si #SF.processus = 0
    CA_TEXTE(S, w / 2, h / 2, "Aucun processus : importez un patrimoine (ou la démonstration).", 14, T.texte3, "middle", faux, 1, faux)
  finsi
  pour chaque p dans SF.processus
    si p.entree.module <> mod_
      mod_ = p.entree.module
      y += 10
      CA_TEXTE(S, 16, y + 16, "▣ " + sisinon(mod_ = nul, "?", mod_), 16, T.texte, "start", vrai, 1, faux)
      inserer(S, "<line x1='16' y1='" + F1(y + 24) + "' x2='" + (w - 16) + "' y2='" + F1(y + 24) + "' stroke='" + T.bord + "' stroke-opacity='0.15'/>")
      y += 34
    finsi
    si y > -80 et y < h + 20
      locale x = 16
      && point d'entrée
      locale gi = GENRE_INFO(p.entree.genre)
      CA_RECT(S, x, y, 220, 44, 12, T.carte, 0.9, gi.coul, 0.8, 1.4)
      CA_TEXTE(S, x + 12, y + 19, gi.ico + " " + COURT(p.entree.nom, 26), 12.5, T.texte, "start", vrai, 1, faux)
      CA_TEXTE(S, x + 12, y + 35, gi.lib, 10.5, T.texte2, "start", faux, 1, faux)
      inserer(SF.vis, {id = p.entree.id, x = x, y = y, w = 220, h = 44})
      x += 232
      && routines
      pour chaque r dans p.routines
        si x < w * 0.62
          locale lw = min(190, #r.nom * 7 + 30)
          inserer(S, "<line x1='" + (x - 12) + "' y1='" + F1(y + 22) + "' x2='" + x + "' y2='" + F1(y + 22) + "' stroke='" + T.texte3 + "' marker-end='url(#f)'/>")
          CA_FORME_BLOC(S, x, y + 8, lw, 28, GENRE_INFO(r.genre).coul, faux, faux)
          CA_TEXTE(S, x + 10, y + 26, COURT(r.nom, 24), 11, "#FFFFFF", "start", vrai, 1, faux)
          inserer(SF.vis, {id = r.id, x = x, y = y + 8, w = lw, h = 28})
          x += lw + 14
        finsi
      suivant
      && données
      locale dx = max(x + 10, w * 0.64)
      locale dy = y
      pour chaque genre_d dans {"ecrit", "lit"}
        locale tdon = sisinon(genre_d = "ecrit", p.ecrit, p.lit)
        locale coul = sisinon(genre_d = "ecrit", "#F87171", "#60A5FA")
        locale noms = clefs(tdon)
        trier(noms)
        pour chaque n dans noms
          locale lw2 = #n * 6.6 + 18
          si dx + lw2 > w - 16
            dx = max(x + 10, w * 0.64)
            dy += 22
          finsi
          CA_RECT(S, dx, dy + 2, lw2, 18, 9, coul, 0.18, coul, 0.8, 1)
          CA_TEXTE(S, dx + 9, dy + 15, n, 10.5, T.texte, "start", faux, 1, faux)
          inserer(SF.vis, {id = tdon[n].id, x = dx, y = dy + 2, w = lw2, h = 18})
          dx += lw2 + 6
        suivant
      suivant
      y = max(y + 56, dy + 30)
    sinon
      y += 56 + 22 * plancher((nbelements(p.lit) + nbelements(p.ecrit)) / 6)
    finsi
  suivant
  inserer(S, "</svg>")
  tl:chargersvg(joindre(S, ""))
retourner

fonction SF_TOUCHE(px, py)
  pour chaque v dans SF.vis
    si px >= v.x et px <= v.x + v.w et py >= v.y et py <= v.y + v.h
      retourner v
    finsi
  suivant
retourner nul

procedure SF_CLIC(ev)
  EV_SCENE(SF.toile, ev)
  locale v = SF_TOUCHE(ev.x, ev.y)
  si v <> nul
    STU.sel = v.id
    SELECTION_CHANGEE()
  finsi
retourner

procedure SF_DOUBLE(ev)
  EV_SCENE(SF.toile, ev)
  locale v = SF_TOUCHE(ev.x, ev.y)
  si v <> nul
    locale nd = ST_NOEUD(v.id)
    si nd <> nul et nd.a_code
      ED_OUVRIR(v.id, nul)
    sinon
      CA_ALLER(v.id, faux)
    finsi
  finsi
retourner
