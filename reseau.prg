&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : réseau de dépendances (amont / aval), généré automatiquement.
&&
&& Le nœud étudié est au centre ; à gauche ce qui dépend de lui (amont : appelants,
&& lecteurs), à droite ce qu'il utilise (aval : tables lues ou écrites, routines appelées). Une colonne par distance, profondeur réglable (1 à 4).
&& Le même moteur sert à l'onglet « Réseau » et à la vue « Dépendances » de chaque éditeur :
&& chaque instance est une table R {toile, cam, focus, prof, cachees, …}.

procedure RE_INIT()
  STU.reseaux = {}
retourner

fonction RE_CREER(conteneur, principal)
  locale R = {cam = {cx = 0, cy = 0, z = 1}, focus = nul, prof = REG.profondeur_reseau, cachees = vrai, dispo = {}, liens = {}, ;
              sale = vrai, drag = nul, vis = {}, sel = nul, principal = principal, W = 800, H = 600, dim_w = 0, dim_h = 0}
  si principal
    locale barre = conteneur:ajouter(ui.rangee())
    barre.ancrage = "haut"
    barre.marge = 4
    barre.espacement = 6
    R.titre = barre:ajouter(ui.etiquette("Réseau de dépendances — sélectionnez un objet sur la carte"))
    R.titre.poids = 1
    R.titre.couleur = "#94A3B8"
    barre:ajouter(ui.etiquette("Profondeur"))
    R.cprof = barre:ajouter(ui.combo())
    pour k = 1 a 4
      R.cprof:ajouter(chaine(k))
    suivant
    R.cprof.valeur = chaine(BORNE(R.prof, 1, 4))
    R.cprof.largeurfixe = 60
    R.cprof.surselection = @RE_PROF
    R.ccach = barre:ajouter(ui.cases({"Dépendances cachées"}))
    R.ccach:cocher(1, vrai)
    R.ccach.surchangement = @RE_CACHEES
    OUTIL(barre, "⌖ Sur la carte", @RE_SUR_CARTE, "Montrer l'objet sur la carte fractale")
    OUTIL(barre, "✎ Éditeur", @RE_EDITEUR, "Ouvrir l'éditeur hybride de l'objet sélectionné")
    OUTIL(barre, "⌂", @RE_CADRER_EV, "Tout le réseau à l'écran")
  finsi
  R.toile = conteneur:ajouter(ui.toile{mode = "lecture", clavier = vrai})
  R.toile.ancrage = "centre"
  R.toile.surmolette = @RE_MOLETTE
  R.toile.surboutonbas = @RE_BAS
  R.toile.surboutonhaut = @RE_HAUT
  R.toile.surdeplacement = @RE_DEPLACE
  R.toile.surdoubleclic = @RE_DOUBLE
  R.toile.surredimension = @RE_REDIM
  inserer(STU.reseaux, R)
retourner R

fonction RE_DE(ev)
  pour chaque R dans STU.reseaux
    si R.toile = ev.id ou R.toile = ev.courant
      retourner R
    finsi
  suivant
retourner nul

procedure RE_TIC()
  pour chaque R dans STU.reseaux
    si R.sale et R.toile <> nul
      R.sale = faux
      RE_RENDRE(R)
    finsi
  suivant
retourner

procedure RE_MONTRER(id)
  && onglet « Réseau » centré sur un objet
  W.vues.valeur = 2
  RE_FOCUS(STU.reseau, id)
retourner

procedure RE_FOCUS(R, id)
  R.focus = id
  R.sel = id
  RE_CALCULER(R)
  RE_CADRER(R)
  si R.titre <> nul
    locale nd = ST_NOEUD(id)
    si nd <> nul
      R.titre.valeur = GENRE_INFO(nd.genre).lib + " " + nd.nom + " — " + (nbelements(R.dispo) - 1) + " objets liés, " + #R.liens + " liens"
    finsi
  finsi
  R.sale = vrai
retourner

procedure RE_CALCULER(R)
  && colonnes par distance, nœuds triés par module puis genre
  R.dispo = {}
  R.liens = {}
  si R.focus = nul
    retourner
  finsi
  locale v = AN_VOISINAGE(R.focus, R.prof)
  locale liens_ = {}
  pour chaque l dans v.liens
    si R.cachees ou non l.cachee
      inserer(liens_, l)
    finsi
  suivant
  R.liens = liens_
  locale cols = {}
  pour chaque k, n dans v.niveaux
    locale nd = ST_NOEUD(valeur(k))
    si nd <> nul
      locale c = chaine(n)
      si cols[c] = nul
        cols[c] = {}
      finsi
      inserer(cols[c], nd)
    finsi
  suivant
  locale cw = 280
  locale ch = 64
  pour chaque c, liste dans cols
    trier(liste, @RE_TRI)
    locale n = valeur(c)
    locale h = #liste * ch
    pour k = 1 a #liste
      R.dispo[chaine(liste[k].id)] = {x = n * cw - 110, y = (k - 1) * ch - h / 2, w = 220, h = 50, niv = n, nd = liste[k]}
    suivant
  suivant
retourner

fonction RE_TRI(a, b)
  si sisinon(a.module = nul, "", a.module) <> sisinon(b.module = nul, "", b.module)
    retourner sisinon(a.module = nul, "", a.module) < sisinon(b.module = nul, "", b.module)
  finsi
  si GENRE_INFO(a.genre).couche <> GENRE_INFO(b.genre).couche
    retourner GENRE_INFO(a.genre).couche < GENRE_INFO(b.genre).couche
  finsi
retourner a.nom < b.nom

procedure RE_CADRER(R)
  locale x1 = 0
  locale y1 = 0
  locale x2 = 0
  locale y2 = 0
  locale premier = vrai
  pour chaque k, d dans R.dispo
    si premier
      x1 = d.x
      y1 = d.y
      x2 = d.x + d.w
      y2 = d.y + d.h
      premier = faux
    sinon
      x1 = min(x1, d.x)
      y1 = min(y1, d.y)
      x2 = max(x2, d.x + d.w)
      y2 = max(y2, d.y + d.h)
    finsi
  suivant
  locale w = max(300, x2 - x1 + 80)
  locale h = max(200, y2 - y1 + 80)
  R.cam = {cx = (x1 + x2) / 2, cy = (y1 + y2) / 2, z = BORNE(min(R.W / w, R.H / h), 0.25, 1.6)}
  R.sale = vrai
retourner

procedure RE_RENDRE(R)
  locale tl = R.toile
  locale w = tl.largeur
  locale h = tl.hauteur
  si w = nul ou w < 50
    w = 900
    h = 600
  finsi
  si R.dim_w <> w ou R.dim_h <> h
    tl:dimensions(w, h)
    R.dim_w = w
    R.dim_h = h
    si R.W <> w
      R.W = w
      R.H = h
      RE_CADRER(R)
    finsi
  finsi
  R.W = w
  R.H = h
  locale T = TH()
  locale S = {"<svg xmlns='http://www.w3.org/2000/svg' width='" + w + "' height='" + h + "' viewBox='0 0 " + w + " " + h + "'>"}
  inserer(S, "<defs><linearGradient id='fondr' x1='0' y1='0' x2='1' y2='1'><stop offset='0' stop-color='" + T.fond2 + "'/><stop offset='1' stop-color='" + T.fond1 + "'/></linearGradient></defs>")
  inserer(S, "<rect x='0' y='0' width='" + w + "' height='" + h + "' fill='url(#fondr)'/>")
  R.vis = {}
  si R.focus = nul
    CA_TEXTE(S, w / 2, h / 2, "Sélectionnez un objet (carte, recherche) puis « Réseau de dépendances ».", 14, T.texte3, "middle", faux, 1, faux)
    inserer(S, "</svg>")
    tl:chargersvg(joindre(S, ""))
    retourner
  finsi
  locale z = R.cam.z
  && bandeaux des colonnes : amont / aval
  pour n = 0 - R.prof a R.prof
    locale cx = (n * 280 - R.cam.cx) * z + w / 2
    locale lib = sisinon(n < 0, "amont " + (0 - n), sisinon(n > 0, "aval " + n, "objet étudié"))
    CA_TEXTE(S, cx, 22, lib, 12, sisinon(n < 0, T.amont, sisinon(n > 0, T.aval, T.texte)), "middle", vrai, 0.9, faux)
  suivant
  && liens
  pour chaque l dans R.liens
    locale a = R.dispo[chaine(l.de)]
    locale b = R.dispo[chaine(l.vers)]
    si a <> nul et b <> nul
      locale ax = (a.x + a.w - R.cam.cx) * z + w / 2
      locale ay = (a.y + a.h / 2 - R.cam.cy) * z + h / 2
      locale bx = (b.x - R.cam.cx) * z + w / 2
      locale by = (b.y + b.h / 2 - R.cam.cy) * z + h / 2
      si b.x <= a.x
        && lien « arrière » : il contourne par le haut
        ax = (a.x + a.w / 2 - R.cam.cx) * z + w / 2
        ay = (a.y - R.cam.cy) * z + h / 2
        bx = (b.x + b.w / 2 - R.cam.cx) * z + w / 2
        by = (b.y - R.cam.cy) * z + h / 2
      finsi
      locale dx = max(40, abs(bx - ax) * 0.45)
      locale coul = COULEUR_NATURE(l.nature)
      locale touche = R.sel <> nul et (l.de = R.sel ou l.vers = R.sel)
      locale d = "M" + F1(ax) + " " + F1(ay) + "C" + F1(ax + dx) + " " + F1(ay) + " " + F1(bx - dx) + " " + F1(by) + " " + F1(bx) + " " + F1(by)
      si b.x <= a.x
        d = "M" + F1(ax) + " " + F1(ay) + "C" + F1(ax) + " " + F1(ay - 60 * z) + " " + F1(bx) + " " + F1(by - 60 * z) + " " + F1(bx) + " " + F1(by)
      finsi
      inserer(S, "<path d='" + d + "' fill='none' stroke='" + coul + "' stroke-width='" + sisinon(touche, "2.6", "1.6") + "' stroke-opacity='" + ;
              sisinon(touche, "0.95", "0.55") + "'" + sisinon(l.cachee, " stroke-dasharray='6 4'", "") + " marker-end='url(#f)'/>")
      si z > 0.7
        CA_TEXTE(S, (ax + bx) / 2, (ay + by) / 2 - 4, minuscule(sisinon(l.nature = nul, "", l.nature)), 9.5 * min(1.2, z), coul, "middle", faux, 0.85, faux)
      finsi
    finsi
  suivant
  && nœuds
  pour chaque k, d dans R.dispo
    locale nd = d.nd
    locale sx = (d.x - R.cam.cx) * z + w / 2
    locale sy = (d.y - R.cam.cy) * z + h / 2
    locale sw = d.w * z
    locale sh = d.h * z
    si sx < w et sy < h et sx + sw > 0 et sy + sh > 0
      locale info = GENRE_INFO(nd.genre)
      locale focus = nd.id = R.focus
      locale sel = nd.id = R.sel
      CA_RECT(S, sx, sy, sw, sh, min(12, sh * 0.25), T.carte, T.carte_op, sisinon(sel, T.selection, sisinon(focus, T.accent, info.coul)), ;
              sisinon(sel ou focus, 1, 0.5), sisinon(sel ou focus, 2.4, 1))
      CA_RECT(S, sx, sy + 4, max(2, sw * 0.03), sh - 8, 0, info.coul, 0.95, nul, 1, 0)
      locale fs = BORNE(13 * z, 0, 18)
      CA_TEXTE(S, sx + sw * 0.07, sy + sh * 0.42, info.ico + " " + CA_TRONQUER(nd.nom, sw * 0.86, fs), fs, T.texte, "start", vrai, 1, faux)
      CA_TEXTE(S, sx + sw * 0.07, sy + sh * 0.78, CA_TRONQUER(info.lib + sisinon(nd.module = nul, "", " · " + nd.module), sw * 0.86, fs * 0.75), fs * 0.75, T.texte2, "start", faux, 1, faux)
      si nd.statut <> nul et nd.statut <> "" et sh > 20
        CA_PASTILLE(S, sx + sw - 9 * z, sy + 9 * z, 6 * z, sisinon(ST_A_STATUT(nd, "cycle"), T.danger, "#F59E0B"), "!")
      finsi
      inserer(R.vis, {id = nd.id, x = sx, y = sy, w = sw, h = sh})
    finsi
  suivant
  CA_TEXTE(S, 12, h - 12, "Double-clic : recentrer sur l'objet · molette : zoom · glisser : déplacer", 11, T.texte3, "start", faux, 1, faux)
  inserer(S, "</svg>")
  tl:chargersvg(joindre(S, ""))
retourner

fonction RE_TOUCHE(R, px, py)
  pour k = #R.vis a 1 pas -1
    locale v = R.vis[k]
    si px >= v.x et px <= v.x + v.w et py >= v.y et py <= v.y + v.h
      retourner v
    finsi
  suivant
retourner nul

procedure RE_REDIM(ev)
  locale R = RE_DE(ev)
  si R <> nul
    R.sale = vrai
  finsi
retourner

procedure RE_MOLETTE(ev)
  locale R = RE_DE(ev)
  si R <> nul
    EV_SCENE(R.toile, ev)
  finsi
  si R = nul ou ev.dy = nul ou ev.dy = 0
    retourner
  finsi
  locale px = sisinon(ev.x = nul, R.W / 2, ev.x)
  locale py = sisinon(ev.y = nul, R.H / 2, ev.y)
  locale wx = R.cam.cx + (px - R.W / 2) / R.cam.z
  locale wy = R.cam.cy + (py - R.H / 2) / R.cam.z
  R.cam.z = BORNE(R.cam.z * (1.15 ^ ev.dy), 0.1, 6)
  R.cam.cx = wx - (px - R.W / 2) / R.cam.z
  R.cam.cy = wy - (py - R.H / 2) / R.cam.z
  R.sale = vrai
retourner

procedure RE_BAS(ev)
  locale R = RE_DE(ev)
  si R <> nul
    EV_SCENE(R.toile, ev)
  finsi
  si R = nul
    retourner
  finsi
  R.toile:focus()
  R.drag = {x = ev.x, y = ev.y, cx = R.cam.cx, cy = R.cam.cy, bouge = faux}
  fen.suivisouris = vrai
retourner

procedure RE_DEPLACE(ev)
  locale R = RE_DE(ev)
  si R <> nul
    EV_SCENE(R.toile, ev)
  finsi
  si R = nul ou R.drag = nul
    retourner
  finsi
  locale dx = ev.x - R.drag.x
  locale dy = ev.y - R.drag.y
  si abs(dx) + abs(dy) > 4
    R.drag.bouge = vrai
  finsi
  si R.drag.bouge
    R.cam.cx = R.drag.cx - dx / R.cam.z
    R.cam.cy = R.drag.cy - dy / R.cam.z
    R.sale = vrai
  finsi
retourner

procedure RE_HAUT(ev)
  locale R = RE_DE(ev)
  si R <> nul
    EV_SCENE(R.toile, ev)
  finsi
  fen.suivisouris = faux
  si R = nul
    retourner
  finsi
  locale d = R.drag
  R.drag = nul
  si d <> nul et d.bouge
    R.cam.cx = d.cx - (ev.x - d.x) / R.cam.z
    R.cam.cy = d.cy - (ev.y - d.y) / R.cam.z
    R.sale = vrai
  finsi
  si d <> nul et non d.bouge
    locale v = RE_TOUCHE(R, ev.x, ev.y)
    R.sel = sisinon(v = nul, nul, v.id)
    R.sale = vrai
    si v <> nul
      STU.sel = v.id
      STU.sel_bloc = nul
      STU.sale = vrai
      SELECTION_CHANGEE()
    finsi
  finsi
retourner

procedure RE_DOUBLE(ev)
  locale R = RE_DE(ev)
  si R <> nul
    EV_SCENE(R.toile, ev)
  finsi
  si R = nul
    retourner
  finsi
  locale v = RE_TOUCHE(R, ev.x, ev.y)
  si v <> nul
    si R.principal
      RE_FOCUS(R, v.id)
    sinon
      && dans un éditeur : ouvrir l'objet voisin dans son propre éditeur
      locale nd = ST_NOEUD(v.id)
      si nd <> nul et nd.a_code
        ED_OUVRIR(v.id, nul)
      sinon
        CA_ALLER(v.id, faux)
      finsi
    finsi
  finsi
retourner

procedure RE_PROF(ev)
  locale R = STU.reseau
  R.prof = BORNE(valeur(R.cprof.valeur), 1, 4)
  REG.profondeur_reseau = R.prof
  ECRIRE_REGLAGES()
  si R.focus <> nul
    RE_FOCUS(R, R.focus)
  finsi
retourner

procedure RE_CACHEES(ev)
  locale R = STU.reseau
  R.cachees = R.ccach:coche(1)
  si R.focus <> nul
    RE_FOCUS(R, R.focus)
  finsi
retourner

procedure RE_SUR_CARTE(ev)
  locale R = STU.reseau
  si R.sel <> nul
    CA_ALLER(R.sel, faux)
  finsi
retourner

procedure RE_EDITEUR(ev)
  locale R = STU.reseau
  si R.sel <> nul
    ED_OUVRIR(R.sel, nul)
  finsi
retourner

procedure RE_CADRER_EV(ev)
  RE_CADRER(STU.reseau)
retourner
