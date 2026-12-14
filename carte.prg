&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : la carte fractale (zoom sémantique continu, à la Google Maps / Figma).
&&
&& Une seule toile vectorielle, redessinée à chaque mouvement de caméra :
&&   niveau 0 Entreprise · 1 Modules · 2 Sous-modules · 3 Objets SQL · 4 Flux (blocs, colonnes)
&&   · 5 Instructions SQL (texte de chaque bloc)
&& Un conteneur « s'ouvre » quand il devient assez grand à l'écran (fondu enchaîné entre sa
&& carte résumée et son contenu) ; un objet montre ses blocs, puis le SQL de chaque bloc.
&& Les liens sont agrégés au niveau visible : flux entre modules de loin, entre objets de près.
&&
&& Souris : molette = zoom autour du pointeur · glisser = déplacer · clic = sélectionner ·
&& double-clic = entrer (conteneur) / ouvrir l'éditeur (objet, bloc) · clic droit = menu.
&& Clavier (carte active) : flèches, + / -, Entrée, Échap (remonter), Origine (vue globale).
&& Le rendu passe par une minuterie unique (CA_TIC) : les événements ne font que demander un
&& rendu, ce qui regroupe les mouvements rapides et sérialise le dessin.

fonction CA_SEUIL_OUVERTURE()
retourner 430

procedure CA_INIT(toile_)
  STU.cam = {cx = MONDE_L() / 2, cy = MONDE_H() / 2, z = 0.5}
  STU.sel = nul
  STU.survol = nul
  STU.vis = {}
  STU.ui = {}
  STU.anim = nul
  STU.sale = vrai
  STU.drag = nul
  STU.souris = {x = 0, y = 0}
  STU.W = 1200
  STU.H = 800
  STU.dim_w = 0
  STU.dim_h = 0
  STU.niveau = 0
  STU.chemin = {}
  STU.cadre_initial = faux
  toile_.surmolette = @CA_MOLETTE
  toile_.surboutonbas = @CA_BAS
  toile_.surboutonhaut = @CA_HAUT
  toile_.surdeplacement = @CA_DEPLACE
  toile_.surdoubleclic = @CA_DOUBLE
  toile_.surclicdroit = @CA_CLIC_DROIT
  toile_.surselection = @CA_MENU_CHOIX
  toile_.surtouchebas = @CA_CLAVIER
  toile_.surredimension = @CA_REDIM
  STU.minuterie = ui.minuterie(33, @CA_TIC, vrai)
retourner

procedure CA_DEMANDER()
  STU.sale = vrai
retourner

procedure CA_REDIM(ev)
  STU.sale = vrai
retourner

procedure CA_TIC()
  && animation de caméra et rendu différé (une seule fois par tic)
  si STU.anim <> nul
    CA_ANIMER()
    STU.sale = vrai
  finsi
  si STU.sale
    STU.sale = faux
    essayer
      si VUE_ACTIVE() = 1
        CA_RENDRE()
      sinon
        && la carte sera redessinée quand on y reviendra
        STU.sale_cachee = vrai
      finsi
    capturer e
      DBG("rendu carte : " + pileerreur())
      STATUT("Rendu de la carte : " + COURT(chaine(e), 160))
    finessayer
  finsi
  essayer
    RE_TIC()
    ED_TIC()
  capturer e2
    STATUT("Rendu : " + COURT(chaine(e2), 160))
  finessayer
retourner

&&
&& Caméra
&&

fonction SX(x)
retourner (x - STU.cam.cx) * STU.cam.z + STU.W / 2

fonction SY(y)
retourner (y - STU.cam.cy) * STU.cam.z + STU.H / 2

fonction CA_MONDE(px, py)
retourner {x = STU.cam.cx + (px - STU.W / 2) / STU.cam.z, y = STU.cam.cy + (py - STU.H / 2) / STU.cam.z}

fonction CA_ZMIN()
retourner 0.05 * STU.W / MONDE_L()

fonction CA_CADRAGE(nd, marge)
  locale m = sisinon(marge = nul, 0.9, marge)
  locale z = min(STU.W * m / nd.w, (STU.H - 40) * m / nd.h)
retourner {cx = nd.x + nd.w / 2, cy = nd.y + nd.h / 2 + 10 / z, z = z}

procedure CA_VOLER(cible)
  locale de = {cx = STU.cam.cx, cy = STU.cam.cy, z = STU.cam.z}
  si non REG.animation
    STU.cam = cible
    STU.sale = vrai
    retourner
  finsi
  locale dist = racine((cible.cx - de.cx) ^ 2 + (cible.cy - de.cy) ^ 2) * min(de.z, cible.z)
  locale bosse = BORNE(dist / (STU.W * 2.5), 0, 0.7)
  locale duree = 0.35 + BORNE(abs(log(cible.z / de.z)) * 0.08, 0, 0.35) + bosse * 0.3
  STU.anim = {de = de, vers = cible, t0 = systeme.horloge(), duree = duree, bosse = bosse}
  STU.sale = vrai
retourner

procedure CA_ANIMER()
  locale a = STU.anim
  locale t = BORNE((systeme.horloge() - a.t0) / a.duree, 0, 1)
  && accélération puis décélération
  locale e = sisinon(t < 0.5, 4 * t * t * t, 1 - ((-2 * t + 2) ^ 3) / 2)
  locale lz = log(a.de.z) + (log(a.vers.z) - log(a.de.z)) * e
  locale z = exp(lz) * (1 - a.bosse * sin(pi() * t))
  STU.cam = {cx = a.de.cx + (a.vers.cx - a.de.cx) * e, cy = a.de.cy + (a.vers.cy - a.de.cy) * e, z = z}
  si t >= 1
    STU.cam = {cx = a.vers.cx, cy = a.vers.cy, z = a.vers.z}
    STU.anim = nul
    CA_APRES_VOL()
  finsi
retourner

procedure CA_APRES_VOL()
  TRACER_ARIANE()
retourner

procedure CA_ZOOM(f, px, py)
  locale avant = CA_MONDE(px, py)
  STU.cam.z = BORNE(STU.cam.z * f, CA_ZMIN(), 5000000)
  && le point sous le pointeur reste en place
  STU.cam.cx = avant.x - (px - STU.W / 2) / STU.cam.z
  STU.cam.cy = avant.y - (py - STU.H / 2) / STU.cam.z
  STU.anim = nul
  STU.sale = vrai
retourner

procedure CA_GLOBAL()
  si STU.racine <> nul
    CA_VOLER(CA_CADRAGE(STU.racine, 0.94))
  finsi
retourner

procedure CA_ALLER(id, ouvrir)
  && centre la carte sur un nœud (et le sélectionne)
  locale nd = ST_NOEUD(id)
  si nd = nul ou nd.w = nul
    retourner
  finsi
  W.vues.valeur = 1
  STU.sel = nd.id
  locale m = 0.9
  si non EST_CONTENEUR(nd.genre) et non ouvrir
    && objet : on le montre dans son sous-module, en gros plan modéré
    m = 0.35
  finsi
  CA_VOLER(CA_CADRAGE(nd, m))
  SELECTION_CHANGEE()
retourner

&&
&& Niveau courant (point au centre de l'écran)
&&

procedure CA_CALCULER_NIVEAU()
  locale chemin_ = {}
  locale nd = STU.racine
  locale z = STU.cam.z
  locale p = {x = STU.cam.cx, y = STU.cam.cy}
  locale niv = 0
  si nd = nul
    STU.niveau = 0
    STU.chemin = {}
    retourner
  finsi
  inserer(chemin_, nd)
  tantque nd <> nul
    locale ouvert = nd.w * z >= CA_SEUIL_OUVERTURE() + 90
    si EST_CONTENEUR(nd.genre) et #nd.enfants > 0
      si non ouvert
        sortir
      finsi
      locale suivant_ = nul
      pour chaque e dans nd.enfants
        si p.x >= e.x et p.x <= e.x + e.w et p.y >= e.y et p.y <= e.y + e.h
          suivant_ = e
        finsi
      suivant
      si suivant_ = nul
        sortir
      finsi
      inserer(chemin_, suivant_)
      nd = suivant_
    sinon
      sortir
    finsi
  fintantque
  locale dernier = chemin_[#chemin_]
  locale g = dernier.genre
  faire cas
  cas g = "ENTREPRISE"
    niv = sisinon(dernier.w * z >= CA_SEUIL_OUVERTURE() + 90, 1, 0)
  cas g = "MODULE"
    niv = sisinon(dernier.w * z >= CA_SEUIL_OUVERTURE() + 90, 2, 1)
  cas g = "SOUSMODULE" ou g = "PAQUETAGE"
    niv = sisinon(dernier.w * z >= CA_SEUIL_OUVERTURE() + 90, 3, 2)
  autrement
    locale sw = dernier.w * z
    niv = sisinon(sw >= 360, 4, 3)
    si sw >= 360
      locale M = ST_MODELE(dernier.id)
      locale pds = max(1, CA_POIDS(M.corps))
      si dernier.h * z * 0.64 / pds >= 44
        niv = 5
      finsi
    finsi
  fincas
  STU.niveau = niv
  STU.chemin = chemin_
retourner

procedure CA_NIVEAU(k)
  && aller au niveau k (0 à 5) en suivant le chemin courant
  si STU.racine = nul
    retourner
  finsi
  W.vues.valeur = 1
  CA_CALCULER_NIVEAU()
  locale ch = STU.chemin
  locale cible = nul
  locale sel = ST_NOEUD(STU.sel)
  faire cas
  cas k = 0
    locale z = 380 / STU.racine.w
    CA_VOLER({cx = STU.racine.x + STU.racine.w / 2, cy = STU.racine.y + STU.racine.h / 2, z = z})
    retourner
  cas k = 1
    cible = STU.racine
  cas k = 2
    cible = CA_A_PROFONDEUR(ch, 1, sel)
  cas k = 3
    cible = CA_A_PROFONDEUR(ch, 2, sel)
  cas k >= 4
    cible = nul
    si sel <> nul et non EST_CONTENEUR(sel.genre)
      cible = sel
    sinon
      pour chaque x dans ch
        si non EST_CONTENEUR(x.genre)
          cible = x
        finsi
      suivant
      si cible = nul
        locale sm = CA_A_PROFONDEUR(ch, 2, sel)
        si sm <> nul
          cible = CA_PREMIER_OBJET(sm)
        finsi
      finsi
    finsi
    si cible <> nul et k = 5
      && gros plan sur le premier bloc : le texte SQL devient lisible
      locale M = ST_MODELE(cible.id)
      locale pds = max(1, CA_POIDS(M.corps))
      locale cad = CA_CADRAGE(cible, 0.9)
      locale besoin = 70 / (cible.h * 0.64 / pds)
      && toute la largeur de l'objet reste à l'écran ; on cadre le haut de ses blocs
      locale z = min(max(cad.z, besoin), STU.W * 0.96 / cible.w)
      STU.sel = cible.id
      locale cy = max(cible.y + cible.h / 2, cible.y + (STU.H * 0.5 - 30) / z)
      si cible.h * z <= STU.H - 60
        cy = cible.y + cible.h / 2
      finsi
      CA_VOLER({cx = cible.x + cible.w / 2, cy = cy, z = z})
      retourner
    finsi
  fincas
  si cible <> nul
    CA_VOLER(CA_CADRAGE(cible, sisinon(k >= 4, 0.85, 0.94)))
  finsi
retourner

fonction CA_A_PROFONDEUR(ch, p, sel)
  && nœud de profondeur p (1 = module, 2 = sous-module) du chemin, de la sélection ou le premier
  si sel <> nul
    locale cs = ST_CHEMIN(sel)
    si #cs > p
      retourner cs[p + 1]
    finsi
  finsi
  si #ch > p
    retourner ch[p + 1]
  finsi
  locale x = STU.racine
  pour i = 1 a p
    si x <> nul et #x.enfants > 0
      x = x.enfants[1]
    finsi
  suivant
retourner x

fonction CA_PREMIER_OBJET(nd)
  pour chaque e dans nd.enfants
    si non EST_CONTENEUR(e.genre) et e.a_code
      retourner e
    finsi
  suivant
  pour chaque e dans nd.enfants
    si non EST_CONTENEUR(e.genre)
      retourner e
    finsi
  suivant
retourner sisinon(#nd.enfants > 0, nd.enfants[1], nul)

&&
&& Primitives SVG
&&

fonction CA_SEUIL_REMPLISSAGE()
  && au-delà de cette part de la fenêtre, une surface décorative n'est plus remplie
retourner 0.3

fonction CA_PART_VISIBLE(x, y, w, h)
  && part de la fenêtre couverte par le rectangle (0 à 1), une fois découpé à ses bords
  locale x1 = max(0, x)
  locale y1 = max(0, y)
  locale x2 = min(STU.W, x + w)
  locale y2 = min(STU.H, y + h)
  si x2 <= x1 ou y2 <= y1
    retourner 0
  finsi
retourner (x2 - x1) * (y2 - y1) / max(1, STU.W * STU.H)

procedure CA_RECT(S, x, y, w, h, rx, fill, fop, stroke, sop, sw)
  locale t = "<rect x='" + F1(x) + "' y='" + F1(y) + "' width='" + F1(max(0, w)) + "' height='" + F1(max(0, h)) + "'"
  si rx > 0
    t = t + " rx='" + F1(rx) + "'"
  finsi
  t = t + " fill='" + fill + "'"
  si fop < 1 et fill <> "none"
    t = t + " fill-opacity='" + chaine(arrondi(fop * 100) / 100) + "'"
  finsi
  si stroke <> nul et stroke <> "none"
    t = t + " stroke='" + stroke + "' stroke-width='" + F1(sw) + "'"
    si sop < 1
      t = t + " stroke-opacity='" + chaine(arrondi(sop * 100) / 100) + "'"
    finsi
  finsi
  inserer(S, t + "/>")
retourner

fonction CA_SYMBOLE(c)
  && glyphe absent de Poppins (flèches, formes géométriques, symboles) : dessiné avec JuliaMono
  locale k = code(c)
retourner k <> nul et (k >= 8592 ou k = 402)

procedure CA_TEXTE(S, x, y, txt, fs, coul, ancre, gras, op, mono)
  si fs < 4.5 ou txt = nul ou txt = ""
    retourner
  finsi
  txt = chaine(txt)
  locale fam = sisinon(mono, "DejaVu Sans Mono", "")
  si non mono
    locale cs = caracteres(txt)
    si CA_SYMBOLE(cs[1])
      si #cs >= 3 et cs[2] = " " et (ancre = nul ou ancre = "start")
        && icône en tête : l'icône, puis le texte
        CA_TEXTE_BRUT(S, x, y, cs[1], fs, coul, ancre, gras, op, "JuliaMono")
        CA_TEXTE(S, x + fs * 1.3, y, rognerg(souschaine(txt, 2)), fs, coul, ancre, gras, op, faux)
        retourner
      finsi
      fam = "JuliaMono"
    sinon
      pour chaque c dans cs
        si CA_SYMBOLE(c)
          fam = "JuliaMono"
          sortir
        finsi
      suivant
    finsi
  finsi
  CA_TEXTE_BRUT(S, x, y, txt, fs, coul, ancre, gras, op, fam)
retourner

procedure CA_TEXTE_BRUT(S, x, y, txt, fs, coul, ancre, gras, op, fam)
  locale t = "<text x='" + F1(x) + "' y='" + F1(y) + "' font-size='" + F1(fs) + "' fill='" + coul + "'"
  si ancre <> nul et ancre <> "start"
    t = t + " text-anchor='" + ancre + "'"
  finsi
  si gras
    t = t + " font-weight='bold'"
  finsi
  si fam <> nul et fam <> ""
    t = t + " font-family='" + fam + "'"
  finsi
  si op <> nul et op < 1
    t = t + " opacity='" + chaine(arrondi(op * 100) / 100) + "'"
  finsi
  inserer(S, t + ">" + XML(txt) + "</text>")
retourner

fonction CA_TRONQUER(txt, largeur, fs)
  locale n = entier(largeur / max(1, fs * 0.56))
  si n < 2
    retourner ""
  finsi
retourner COURT(txt, n)

procedure CA_CERCLE(S, x, y, r, fill, fop, stroke)
  inserer(S, "<circle cx='" + F1(x) + "' cy='" + F1(y) + "' r='" + F1(r) + "' fill='" + fill + "'" + ;
          sisinon(fop < 1, " fill-opacity='" + chaine(arrondi(fop * 100) / 100) + "'", "") + ;
          sisinon(stroke <> nul, " stroke='" + sisinon(stroke = nul, "", stroke) + "' stroke-width='1'", "") + "/>")
retourner

procedure CA_ZONE(genre_, x, y, w, h, donnees)
  && zone cliquable de l'interface dessinée (boutons, mini-carte, fil d'Ariane…)
  inserer(STU.ui, {genre = genre_, x = x, y = y, w = w, h = h, d = donnees})
retourner

&&
&& Rendu
&&

procedure CA_RENDRE()
  locale t0 = systeme.horloge()
  locale tl = W.carte
  locale w = tl.largeur
  locale h = tl.hauteur
  si w = nul ou w < 50
    w = 1200
    h = 800
  finsi
  si STU.dim_w <> w ou STU.dim_h <> h
    tl:dimensions(w, h)
    STU.dim_w = w
    STU.dim_h = h
  finsi
  STU.W = w
  STU.H = h
  si non STU.cadre_initial et STU.racine <> nul et w > 300
    STU.cadre_initial = vrai
    STU.cam = CA_CADRAGE(STU.racine, 0.94)
  finsi
  locale T = TH()
  locale S = {"<svg xmlns='http://www.w3.org/2000/svg' width='" + w + "' height='" + h + "' viewBox='0 0 " + w + " " + h + "'>"}
  inserer(S, "<defs><linearGradient id='fond' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='" + T.fond2 + "'/><stop offset='1' stop-color='" + T.fond1 + "'/></linearGradient>" + ;
             "<linearGradient id='verre' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#FFFFFF' stop-opacity='" + sisinon(T.sombre, "0.10", "0.85") + ;
             "'/><stop offset='1' stop-color='#FFFFFF' stop-opacity='" + sisinon(T.sombre, "0.02", "0.45") + "'/></linearGradient></defs>")
  inserer(S, "<rect x='0' y='0' width='" + w + "' height='" + h + "' fill='url(#fond)'/>")
  CA_GRILLE(S, T)
  STU.vis = {}
  STU.ui = {}
  STU.dessin = {}
  si STU.racine = nul
    CA_ACCUEIL(S, T)
  sinon
    && liens ordinaires sous les nœuds (les cartes les recouvrent), liens de la sélection par-dessus
    si REG.liens
      CA_LIENS(S, T, 1)
    finsi
    CA_NOEUD(S, T, STU.racine, 0)
    si REG.liens et STU.sel <> nul
      CA_LIENS(S, T, 2)
    finsi
    CA_CALCULER_NIVEAU()
    CA_ARIANE(S, T)
    CA_ECHELLE(S, T)
    si REG.minicarte
      CA_MINICARTE(S, T)
    finsi
    CA_LEGENDE(S, T)
  finsi
  inserer(S, "</svg>")
  locale svg = joindre(S, "")
  si systeme.env("STUDIO_DEBUG") <> nul
    fichier.ecrire(fichier.joindre(fichier.dossiertemp(), "studio_carte.svg"), svg)
  finsi
  locale t1 = systeme.horloge()
  tl:chargersvg(svg)
  DBG("carte : " + arrondi((t1 - t0) * 1000) + " ms SVG + " + arrondi((systeme.horloge() - t1) * 1000) + " ms chargement, " + #S + " éléments, niveau " + STU.niveau)
  NIVEAU_UI(STU.niveau)
retourner

procedure CA_GRILLE(S, T)
  && grille adaptative : un pas « rond » de 30 à 75 pixels
  locale z = STU.cam.z
  locale pas = 1
  locale base_ = 10 ^ plancher(log(30 / z, 10))
  pour chaque m dans {1, 2, 5, 10}
    si base_ * m * z >= 30
      pas = base_ * m
      sortir
    finsi
  suivant
  locale m0 = CA_MONDE(0, 0)
  locale x = plancher(m0.x / pas) * pas
  locale l = {}
  locale n = 0
  tantque SX(x) <= STU.W et n < 200
    inserer(l, "M" + F1(SX(x)) + " 0V" + F1(STU.H))
    x += pas
    n += 1
  fintantque
  locale y = plancher(m0.y / pas) * pas
  n = 0
  tantque SY(y) <= STU.H et n < 200
    inserer(l, "M0 " + F1(SY(y)) + "H" + F1(STU.W))
    y += pas
    n += 1
  fintantque
  inserer(S, "<path d='" + joindre(l, "") + "' stroke='" + T.grille + "' stroke-width='1' stroke-opacity='0.45' fill='none'/>")
retourner

procedure CA_ACCUEIL(S, T)
  locale cx = STU.W / 2
  locale cy = STU.H / 2
  CA_RECT(S, cx - 300, cy - 150, 600, 300, 28, "url(#verre)", 1, T.bord, T.bord_op, 1)
  CA_TEXTE(S, cx, cy - 80, "SQL Studio", 34, T.texte, "middle", vrai, 1, faux)
  CA_TEXTE(S, cx, cy - 46, "Analyser · concevoir · documenter · maintenir vos systèmes SQL", 15, T.texte2, "middle", faux, 1, faux)
  CA_TEXTE(S, cx, cy - 20, "Aucun patrimoine dans ce projet.", 14, T.texte3, "middle", faux, 1, faux)
  locale bx = cx - 280
  pour chaque b dans {{"✦ Démonstration", "demo"}, {"⇣ Importer…", "importer"}, {"◎ Ouvrir…", "projet"}}
    CA_RECT(S, bx, cy + 20, 180, 46, 14, T.accent, 0.18, T.accent, 0.6, 1)
    CA_TEXTE(S, bx + 90, cy + 49, b[1], 15, T.texte, "middle", vrai, 1, faux)
    CA_ZONE("accueil", bx, cy + 20, 160, 46, b[2])
    bx += 190
  suivant
  CA_TEXTE(S, cx, cy + 110, "Molette : zoom · glisser : déplacer · double-clic : entrer / ouvrir · Ctrl+K : chercher", 12, T.texte3, "middle", faux, 1, faux)
retourner

procedure CA_NOEUD(S, T, nd, prof)
  locale z = STU.cam.z
  locale sx = SX(nd.x)
  locale sy = SY(nd.y)
  locale sw = nd.w * z
  locale sh = nd.h * z
  si sx > STU.W ou sy > STU.H ou sx + sw < 0 ou sy + sh < 0 ou sw < 2
    retourner
  finsi
  STU.dessin[chaine(nd.id)] = {x = sx, y = sy, w = sw, h = sh}
  inserer(STU.vis, {id = nd.id, x = sx, y = sy, w = sw, h = sh, genre = "noeud", prof = prof})
  si EST_CONTENEUR(nd.genre) ou #nd.enfants > 0
    CA_CONTENEUR(S, T, nd, sx, sy, sw, sh, prof)
  sinon
    CA_OBJET(S, T, nd, sx, sy, sw, sh)
  finsi
retourner

procedure CA_CONTENEUR(S, T, nd, sx, sy, sw, sh, prof)
  locale seuil = CA_SEUIL_OUVERTURE()
  locale ouv = BORNE((sw - seuil) / 180, 0, 1)
  si nd.genre = "PAQUETAGE"
    ouv = BORNE((sw - 360) / 140, 0, 1)
  finsi
  locale coul = sisinon(nd.couleur <> nul, nd.couleur, sisinon(nd.couleur_module <> nul, nd.couleur_module, GENRE_INFO(nd.genre).coul))
  locale rx = min(26, max(2, min(sw, sh) * 0.06))
  locale sel = STU.sel = nd.id
  locale survol = STU.survol = nd.id
  && cadre de verre
  locale fop = sisinon(nd.genre = "ENTREPRISE", 0.35, 1)
  && un grand conteneur n'est pas rempli (son verre, presque transparent, coûterait une
  && passe sur toute la fenêtre) : seuls son bord, son filet et son titre sont tracés
  locale remplir = CA_PART_VISIBLE(sx, sy, sw, sh) < CA_SEUIL_REMPLISSAGE()
  CA_RECT(S, sx, sy, sw, sh, rx, sisinon(remplir, "url(#verre)", "none"), fop, sisinon(sel, T.selection, sisinon(survol, coul, T.bord)), ;
          sisinon(sel ou survol, 0.9, T.bord_op + 0.06 * (1 - ouv)), sisinon(sel, 2.5, 1))
  && filet de couleur en haut
  si sw > 24
    CA_RECT(S, sx + rx, sy, sw - 2 * rx, max(1.5, min(4, sh * 0.012)), 0, coul, 0.85, nul, 1, 0)
  finsi
  locale info = GENRE_INFO(nd.genre)
  && carte résumée : elle s'efface vite, avant que le contenu ne soit tout à fait là
  locale a = BORNE(1 - (sw - seuil) / 70, 0, 1)
  si a > 0 et sw >= 18
    locale st = ST_STATS(nd)
    locale fs = BORNE(sh * 0.14, 0, 30)
    inserer(S, "<g opacity='" + chaine(arrondi(a * 100) / 100) + "'>")
    locale ic = BORNE(sh * 0.12, 0, 26)
    si ic > 3
      CA_CERCLE(S, sx + sw * 0.08 + ic, sy + sh * 0.24 + ic * 0.2, ic, coul, 0.22, nul)
      CA_TEXTE(S, sx + sw * 0.08 + ic, sy + sh * 0.24 + ic * 0.62, info.ico, ic * 1.1, coul, "middle", vrai, 1, faux)
    finsi
    CA_TEXTE(S, sx + sw * 0.08 + ic * 2.4, sy + sh * 0.24 + fs * 0.4, CA_TRONQUER(nd.nom, sw * 0.84 - ic * 2.4, fs), fs, T.texte, "start", vrai, 1, faux)
    locale fs2 = fs * 0.55
    CA_TEXTE(S, sx + sw * 0.08, sy + sh * 0.52, CA_TRONQUER(info.lib + " · " + st.objets + " objets" + sisinon(st.alertes > 0, " · " + st.alertes + " alertes", ""), sw * 0.84, fs2), ;
             fs2, T.texte2, "start", faux, 1, faux)
    && répartition par genre
    CA_BARRE_GENRES(S, sx + sw * 0.08, sy + sh * 0.66, sw * 0.84, max(2, sh * 0.06), st)
    && légende de la barre
    si fs2 > 6
      locale lx = sx + sw * 0.08
      locale ly = sy + sh * 0.85
      pour chaque g dans {"API", "PROCEDURE", "FONCTION", "VUE", "TABLE"}
        si st.genres[g] <> nul
          locale lib = GENRE_INFO(g).ico + " " + st.genres[g]
          CA_TEXTE(S, lx, ly, lib, fs2 * 0.9, GENRE_INFO(g).coul, "start", faux, 1, faux)
          lx += (#lib + 1.5) * fs2 * 0.55
        finsi
      suivant
    finsi
    si st.cycles > 0 et ic > 4
      CA_PASTILLE(S, sx + sw - ic * 1.6, sy + ic * 1.6, ic * 0.75, T.danger, "⟳")
    finsi
    inserer(S, "</g>")
  finsi
  && contenu
  si ouv > 0
    locale a2 = arrondi(ouv * 100) / 100
    inserer(S, "<g opacity='" + chaine(a2) + "'>")
    && en-tête
    locale tete = nd.h * STU.cam.z * sisinon(nd.genre = "ENTREPRISE", 0.09, 0.15)
    locale fs = BORNE(tete * 0.42, 0, 34)
    CA_TEXTE(S, sx + sw * 0.03, sy + tete * 0.62, info.ico + "  " + nd.nom, fs, T.texte, "start", vrai, 1, faux)
    locale st = ST_STATS(nd)
    CA_TEXTE(S, sx + sw * 0.97, sy + tete * 0.62, info.lib + " · " + st.objets + " objets", fs * 0.5, T.texte2, "end", faux, 1, faux)
    && bandes des couches (sous-modules, packages)
    si nd.bandes <> nul
      pour chaque b dans nd.bandes
        locale by = SY(b.y)
        locale bh = b.h * STU.cam.z
        si by < STU.H et by + bh > 0
          locale bx_ = SX(b.x)
          locale bw_ = (nd.w * 0.94) * STU.cam.z
          && les bandes suivent leur conteneur : remplies seulement s'il l'est lui-même
          si remplir et CA_PART_VISIBLE(bx_, by, bw_, bh) < CA_SEUIL_REMPLISSAGE()
            CA_RECT(S, bx_, by - bh * 0.02, bw_, bh * 1.04, min(12, bh * 0.08), T.verre, T.verre_op * 0.8, nul, 1, 0)
          sinon
            && grande bande : un simple filet de séparation au-dessus
            inserer(S, "<line x1='" + F1(max(0, bx_)) + "' y1='" + F1(by - bh * 0.02) + "' x2='" + F1(min(STU.W, bx_ + bw_)) + "' y2='" + F1(by - bh * 0.02) + ;
                    "' stroke='" + T.bord + "' stroke-opacity='" + T.bord_op + "'/>")
          finsi
          locale fsb = BORNE(b.lab * STU.cam.z * 0.11, 0, 15)
          CA_TEXTE(S, SX(b.x) + 6, by + bh / 2 + fsb * 0.35, CA_TRONQUER(ST_LIBELLE_COUCHE(b.couche), b.lab * STU.cam.z - 8, fsb), fsb, T.texte3, "start", vrai, 1, faux)
        finsi
      suivant
    finsi
    pour chaque e dans nd.enfants
      CA_NOEUD(S, T, e, prof + 1)
    suivant
    inserer(S, "</g>")
  finsi
retourner

procedure CA_BARRE_GENRES(S, x, y, w, h, st)
  si st.objets = 0 ou w < 8
    retourner
  finsi
  locale xx = x
  pour chaque g dans {"API", "JOB", "ETL", "CONNECTEUR", "PROCEDURE", "PAQUETAGE", "DECLENCHEUR", "FONCTION", "VUE", "VUE_MAT", "TABLE", "TYPE", "SEQUENCE", "FICHIER"}
    locale n = st.genres[g]
    si n <> nul
      locale lw = w * n / st.objets
      CA_RECT(S, xx, y, max(0.5, lw - 1), h, min(h / 2, 3), GENRE_INFO(g).coul, 0.85, nul, 1, 0)
      xx += lw
    finsi
  suivant
retourner

procedure CA_PASTILLE(S, x, y, r, coul, glyphe)
  CA_CERCLE(S, x, y, r, coul, 0.9, nul)
  CA_TEXTE(S, x, y + r * 0.42, glyphe, r * 1.2, "#FFFFFF", "middle", vrai, 1, faux)
retourner

procedure CA_OBJET(S, T, nd, sx, sy, sw, sh)
  locale info = GENRE_INFO(nd.genre)
  locale coul = info.coul
  locale sel = STU.sel = nd.id
  locale survol = STU.survol = nd.id
  si sw < 26
    && de loin : une tuile colorée
    CA_RECT(S, sx, sy, sw, sh, min(sw, sh) * 0.2, coul, sisinon(sel, 1, 0.75), sisinon(sel, T.selection, nul), 1, 1.5)
    retourner
  finsi
  locale rx = min(16, min(sw, sh) * 0.1)
  locale dossier_ = ST_DOSSIER_INTELLIGENT(nd)
  && onglet de dossier (procédure complexe)
  si dossier_
    inserer(S, "<path d='M" + F1(sx + rx * 0.5) + " " + F1(sy + sh * 0.02) + "L" + F1(sx + sw * 0.08) + " " + F1(sy - sh * 0.07) + "L" + ;
               F1(sx + sw * 0.34) + " " + F1(sy - sh * 0.07) + "L" + F1(sx + sw * 0.4) + " " + F1(sy + sh * 0.02) + "Z' fill='" + coul + "' fill-opacity='0.55'/>")
  finsi
  locale grande = CA_PART_VISIBLE(sx, sy, sw, sh) >= CA_SEUIL_REMPLISSAGE()
  CA_RECT(S, sx, sy, sw, sh, rx, sisinon(grande, "none", T.carte), T.carte_op, sisinon(sel, T.selection, sisinon(survol, T.accent, coul)), ;
          sisinon(sel ou survol, 1, 0.45), sisinon(sel, 2.5, sisinon(survol, 1.6, 1)))
  && reflet de verre
  si non grande
    CA_RECT(S, sx + 1, sy + 1, sw - 2, sh * 0.45, rx, "url(#verre)", 0.9, nul, 1, 0)
  finsi
  && bandeau de couleur à gauche
  CA_RECT(S, sx, sy + rx * 0.6, max(2, sw * 0.03), sh - rx * 1.2, 0, coul, 0.95, nul, 1, 0)
  locale int = BORNE((sw - 300) / 120, 0, 1)
  && tête : icône, nom, sous-titre (réduite quand l'intérieur apparaît)
  locale th = sisinon(int > 0, sh * (0.26 - 0.1 * int), sh)
  locale fs = BORNE(min(th * 0.24, sw * 0.075), 0, 20)
  locale ic = BORNE(min(th * 0.2, sw * 0.08), 0, 15)
  locale ix = sx + sw * 0.07 + ic
  locale iy = sy + sisinon(int > 0, th * 0.5, sh * 0.36)
  si ic > 3
    CA_CERCLE(S, ix, iy, ic, coul, 0.2, nul)
    CA_TEXTE(S, ix, iy + ic * 0.42, info.ico, ic * 1.15, coul, "middle", vrai, 1, faux)
  finsi
  locale tx = ix + ic * 1.6
  CA_TEXTE(S, tx, iy + fs * 0.1, CA_TRONQUER(nd.nom, sx + sw - tx - sw * 0.05, fs), fs, T.texte, "start", vrai, 1, faux)
  locale fs2 = fs * 0.62
  locale sous = info.lib
  si nd.a_code et nd.complexite <> nul
    sous = sous + " · cx " + nd.complexite
  finsi
  si nd.lignes_code <> nul et nd.lignes_code > 0
    sous = sous + " · " + nd.lignes_code + " l."
  finsi
  si nd.nb_lignes <> nul et nd.genre = "TABLE"
    sous = sous + " · " + NB(nd.nb_lignes) + " lignes"
  finsi
  si dossier_
    sous = sous + " · dossier"
  finsi
  CA_TEXTE(S, tx, iy + fs * 0.1 + fs2 * 1.45, CA_TRONQUER(sous, sx + sw - tx - sw * 0.05, fs2), fs2, T.texte2, "start", faux, 1, faux)
  && pastilles d'état
  locale bx = sx + sw - ic * 1.4
  locale by = sy + ic * 1.3
  si ic > 4
    pour chaque b dans {{"cycle", T.danger, "⟳"}, {"mort", "#F97316", "†"}, {"inutilise", "#64748B", "∅"}, {"orphelin", "#64748B", "∅"}, ;
                        {"cachee", "#A78BFA", "◐"}, {"complexe", "#F59E0B", "▲"}}
      si ST_A_STATUT(nd, b[1])
        CA_PASTILLE(S, bx, by, ic * 0.7, b[2], b[3])
        bx -= ic * 1.6
      finsi
    suivant
  finsi
  && de près : l'intérieur (flux de blocs, colonnes)
  si int > 0
    inserer(S, "<g opacity='" + chaine(arrondi(int * 100) / 100) + "'>")
    locale rx0 = sx + sw * 0.05
    locale ry0 = sy + th
    locale rw = sw * 0.9
    locale rh = sh - th - sh * 0.04
    si nd.a_code
      locale M = ST_MODELE(nd.id)
      si #M.corps = 0
        CA_TEXTE(S, rx0, ry0 + 20, "(aucune instruction)", 12, T.texte3, "start", faux, 1, faux)
      sinon
        locale pds = max(1, CA_POIDS(M.corps))
        locale unite = rh / pds
        CA_BLOCS(S, T, M.corps, rx0, ry0, rw, unite, nd.id)
      finsi
    sinonsi nd.genre = "TABLE" ou nd.genre = "VUE" ou nd.genre = "VUE_MAT"
      CA_COLONNES(S, T, nd, rx0, ry0, rw, rh)
    sinon
      CA_TEXTE(S, rx0, ry0 + 18, CA_TRONQUER(sisinon(nd.description = nul, info.lib, nd.description), rw, 12), 12, T.texte2, "start", faux, 1, faux)
    finsi
    inserer(S, "</g>")
  finsi
retourner

&&
&& Intérieur d'un objet : blocs (niveau 4) et SQL des blocs (niveau 5)
&&

fonction CA_POIDS(liste)
  && hauteur d'une liste de blocs, en unités (un bloc simple = 1) ; mise en cache par bloc
  locale p = 0
  pour chaque nd dans liste
    si nd.c_poids = nul
      locale q = 1
      si BL_COMPOSE(nd)
        locale k = 0
        pour chaque sl dans BL_SOUS_LISTES(nd)
          k += 1
          si k > 1
            q += CA_BRAS()
          finsi
          locale ps = CA_POIDS(sl.liste)
          q += sisinon(ps = 0, CA_FENTE(), ps)
        suivant
        q += CA_PIED()
      finsi
      nd.c_poids = q
    finsi
    p += nd.c_poids
  suivant
retourner p

&& proportions d'un bloc en C, en unités : bras intermédiaire (SINON…), fente vide, pied
fonction CA_BRAS()
retourner 0.5

fonction CA_FENTE()
retourner 0.5

fonction CA_PIED()
retourner 0.35

fonction CA_BLOCS(S, T, liste, x, y, w, u, objet)
  && dessine une liste de blocs à partir de y ; renvoie le y suivant (les blocs se touchent)
  pour chaque nd dans liste
    y = CA_BLOC(S, T, nd, x, y, w, u, objet)
  suivant
retourner y

fonction CA_BLOC(S, T, nd, x, y, w, u, objet)
  locale hauteur = u * CA_POIDS({nd})
  && hors de la fenêtre : rien n'est tracé, ni le bloc ni ses descendants
  si y > STU.H ou y + hauteur < 0 ou x > STU.W ou x + w < 0
    retourner y + hauteur
  finsi
  locale coul = COULEUR_BLOC(nd.genre)
  locale info = BLOC_TYPE(nd.genre)
  locale sel = STU.sel = objet et STU.sel_bloc = nd.id
  si non BL_COMPOSE(nd)
    CA_FORME_BLOC(S, x, y, w, u, coul, sel, faux)
    CA_TEXTE_BLOC(S, T, nd, info, x, y, w, u, vrai)
    inserer(STU.vis, {id = objet, x = x, y = y, w = w, h = u, genre = "bloc", bloc = nd.id})
    retourner y + u
  finsi
  && bloc en C : un seul contour (en-tête, bras, pied) ; les enfants sont posés dans les fentes
  locale ind = max(4, w * 0.06)
  locale parties = {{y = y, h = u, w = w}}
  locale fentes = {}
  locale yy = y + u
  locale k = 0
  pour chaque sl dans BL_SOUS_LISTES(nd)
    k += 1
    si k > 1
      inserer(parties, {y = yy, h = u * CA_BRAS(), w = w, lib = sl.lib})
      yy += u * CA_BRAS()
    finsi
    locale ps = CA_POIDS(sl.liste)
    inserer(fentes, {y = yy, liste = sl.liste, vide = ps = 0})
    yy += u * sisinon(ps = 0, CA_FENTE(), ps)
  suivant
  inserer(parties, {y = yy, h = u * CA_PIED(), w = w})
  CA_FORME_C(S, x, parties, ind, coul, sel)
  CA_TEXTE_BLOC(S, T, nd, info, x, y, w, u, faux)
  inserer(STU.vis, {id = objet, x = x, y = y, w = w, h = u, genre = "bloc", bloc = nd.id})
  && libellés des bras (SINON, EN CAS D'ERREUR, QUAND…)
  pour chaque p dans parties
    si p.lib <> nul et p.h >= 7
      CA_TEXTE(S, x + ind + 4, p.y + p.h * 0.68, CA_TRONQUER(p.lib, w - ind - 8, BORNE(p.h * 0.55, 0, 12)), BORNE(p.h * 0.55, 0, 12), "#FFFFFF", "start", vrai, 0.95, faux)
    finsi
  suivant
  pour chaque f dans fentes
    si f.vide
      CA_RECT(S, x + ind + 3, f.y + u * 0.08, w - ind - 6, u * CA_FENTE() - u * 0.16, min(6, u * 0.1), coul, 0.08, coul, 0.35, 1)
    sinon
      CA_BLOCS(S, T, f.liste, x + ind, f.y, w - ind, u, objet)
    finsi
  suivant
retourner yy + u * CA_PIED()

procedure CA_FORME_C(S, x, parties, ind, coul, sel)
  && contour continu d'un bloc composé : en-tête, bras intermédiaires et pied reliés par le
  && montant gauche ; encoches et tenons alignés sur ceux des blocs simples (emboîtement)
  locale p0 = parties[1]
  locale y0 = p0.y
  locale w0 = p0.w
  locale r = min(8, p0.h * 0.18)
  locale e1 = min(w0 * 0.06, 18)
  locale ew = min(w0 * 0.08, 22)
  locale eh = min(p0.h * 0.12, 5)
  locale xi = x + ind
  locale wi = w0 - ind
  locale e1i = min(wi * 0.06, 18)
  locale ewi = min(wi * 0.08, 22)
  && haut de l'en-tête (encoche extérieure) puis côté droit
  locale d = "M" + F1(x + r) + " " + F1(y0) + "H" + F1(x + e1) + "L" + F1(x + e1 + eh) + " " + F1(y0 + eh) + "H" + F1(x + e1 + ew - eh) + ;
             "L" + F1(x + e1 + ew) + " " + F1(y0) + "H" + F1(x + w0 - r) + "Q" + F1(x + w0) + " " + F1(y0) + " " + F1(x + w0) + " " + F1(y0 + r) + ;
             "V" + F1(y0 + p0.h - r) + "Q" + F1(x + w0) + " " + F1(y0 + p0.h) + " " + F1(x + w0 - r) + " " + F1(y0 + p0.h)
  pour k = 1 a #parties - 1
    locale cur = parties[k]
    locale nxt = parties[k + 1]
    locale yb = cur.y + cur.h
    locale yt = nxt.y
    locale ri = min(6, max(0, (yt - yb) / 2))
    locale r2 = min(r, nxt.h * 0.3)
    && dessous de la partie (tenon vers la fente), montant intérieur, dessus de la suivante (encoche)
    d = d + "H" + F1(xi + e1i + ewi) + "L" + F1(xi + e1i + ewi - eh) + " " + F1(yb + eh) + "H" + F1(xi + e1i + eh) + "L" + F1(xi + e1i) + " " + F1(yb) + ;
        "H" + F1(xi + ri) + "Q" + F1(xi) + " " + F1(yb) + " " + F1(xi) + " " + F1(yb + ri) + "V" + F1(yt - ri) + ;
        "Q" + F1(xi) + " " + F1(yt) + " " + F1(xi + ri) + " " + F1(yt) + "H" + F1(xi + e1i) + "L" + F1(xi + e1i + eh) + " " + F1(yt + eh) + ;
        "H" + F1(xi + e1i + ewi - eh) + "L" + F1(xi + e1i + ewi) + " " + F1(yt) + "H" + F1(x + nxt.w - r2) + ;
        "Q" + F1(x + nxt.w) + " " + F1(yt) + " " + F1(x + nxt.w) + " " + F1(yt + r2) + "V" + F1(yt + nxt.h - r2) + ;
        "Q" + F1(x + nxt.w) + " " + F1(yt + nxt.h) + " " + F1(x + nxt.w - r2) + " " + F1(yt + nxt.h)
  suivant
  && dessous du pied (tenon extérieur) puis côté gauche
  locale pl = parties[#parties]
  locale yf = pl.y + pl.h
  locale rf = min(r, pl.h * 0.3)
  d = d + "H" + F1(x + e1 + ew) + "L" + F1(x + e1 + ew - eh) + " " + F1(yf + eh) + "H" + F1(x + e1 + eh) + "L" + F1(x + e1) + " " + F1(yf) + ;
      "H" + F1(x + rf) + "Q" + F1(x) + " " + F1(yf) + " " + F1(x) + " " + F1(yf - rf) + "V" + F1(y0 + r) + "Q" + F1(x) + " " + F1(y0) + " " + F1(x + r) + " " + F1(y0) + "Z"
  inserer(S, "<path d='" + d + "' fill='" + coul + "' fill-opacity='0.92'" + sisinon(sel, " stroke='#FFFFFF' stroke-width='2.5'", " stroke='#000000' stroke-opacity='0.25' stroke-width='1'") + "/>")
retourner

procedure CA_FORME_BLOC(S, x, y, w, h, coul, sel, compose)
  && forme Scratch : encoche en haut, tenon en bas
  si h < 3
    CA_RECT(S, x, y, w, max(1, h), 0, coul, 0.9, nul, 1, 0)
    retourner
  finsi
  locale r = min(8, h * 0.18)
  locale e1 = x + min(w * 0.06, 18)
  locale ew = min(w * 0.08, 22)
  locale eh = min(h * 0.12, 5)
  locale d = "M" + F1(x + r) + " " + F1(y) + "H" + F1(e1) + "L" + F1(e1 + eh) + " " + F1(y + eh) + "H" + F1(e1 + ew - eh) + "L" + F1(e1 + ew) + " " + F1(y) + ;
             "H" + F1(x + w - r) + "Q" + F1(x + w) + " " + F1(y) + " " + F1(x + w) + " " + F1(y + r) + "V" + F1(y + h - r) + ;
             "Q" + F1(x + w) + " " + F1(y + h) + " " + F1(x + w - r) + " " + F1(y + h) + "H" + F1(e1 + ew) + "L" + F1(e1 + ew - eh) + " " + F1(y + h + eh) + ;
             "H" + F1(e1 + eh) + "L" + F1(e1) + " " + F1(y + h) + "H" + F1(x + r) + "Q" + F1(x) + " " + F1(y + h) + " " + F1(x) + " " + F1(y + h - r) + ;
             "V" + F1(y + r) + "Q" + F1(x) + " " + F1(y) + " " + F1(x + r) + " " + F1(y) + "Z"
  inserer(S, "<path d='" + d + "' fill='" + coul + "' fill-opacity='0.92'" + sisinon(sel, " stroke='#FFFFFF' stroke-width='2.5'", " stroke='#000000' stroke-opacity='0.25' stroke-width='1'") + "/>")
retourner

procedure CA_TEXTE_BLOC(S, T, nd, info, x, y, w, h, avec_sql)
  si h < 9
    retourner
  finsi
  locale fs = BORNE(min(h * 0.42, 16), 0, 16)
  si h >= 44
    fs = BORNE(min(16, 8 + h * 0.05), 0, 16)
  finsi
  locale ty = y + sisinon(h >= 44, fs * 1.3, h * 0.5 + fs * 0.36)
  CA_TEXTE(S, x + w * 0.03 + fs * 0.2, ty, info.ico, fs, "#FFFFFF", "start", vrai, 0.9, faux)
  CA_TEXTE(S, x + w * 0.03 + fs * 1.9, ty, CA_TRONQUER(BL_TITRE(nd), w * 0.9 - fs * 2, fs), fs, "#FFFFFF", "start", vrai, 1, faux)
  && niveau 5 : le SQL du bloc
  si h >= 44 et avec_sql
    locale txt = sisinon(nd.sql = nul ou nd.sql = "", "", nd.sql)
    si txt = ""
      txt = BL_SQL_SIMPLE(nd, {d = sisinon(nd.dial_src = nul, "tsql", nd.dial_src), source = sisinon(nd.dial_src = nul, "tsql", nd.dial_src)})
    finsi
    locale fm = BORNE(min(h * 0.17, 13), 0, 13)
    locale ly = ty + fm * 1.5
    pour chaque l dans decouper(txt, car(10))
      si ly > y + h - fm * 0.4
        sortir
      finsi
      CA_TEXTE(S, x + w * 0.04, ly, CA_TRONQUER(l, w * 0.92, fm * 1.02), fm, "#FFFFFF", "start", faux, 0.88, vrai)
      ly += fm * 1.32
    suivant
  sinonsi h >= 44 et BL_COMPOSE(nd)
    locale fm = BORNE(min(h * 0.17, 13), 0, 13)
    locale c = sisinon(nd.props.condition = nul, "", nd.props.condition)
    si c <> ""
      CA_TEXTE(S, x + w * 0.04, ty + fm * 1.6, CA_TRONQUER(c, w * 0.92, fm * 1.02), fm, "#FFFFFF", "start", faux, 0.88, vrai)
    finsi
  finsi
retourner

procedure CA_COLONNES(S, T, nd, x, y, w, h)
  locale cols = ST_COLONNES(nd.id)
  si #cols = 0
    CA_TEXTE(S, x, y + 16, "(colonnes inconnues)", 11, T.texte3, "start", faux, 1, faux)
    retourner
  finsi
  locale u = h / max(#cols, 5)
  locale fs = BORNE(u * 0.48, 0, 15)
  pour k = 1 a #cols
    locale c = cols[k]
    locale yy = y + (k - 1) * u
    si yy > STU.H
      sortir
    finsi
    si yy + u >= 0
      CA_RECT(S, x, yy + u * 0.06, w, u * 0.88, min(5, u * 0.2), sisinon(c.pk, "#F59E0B", T.verre), sisinon(c.pk, 0.16, T.verre_op * 1.4), nul, 1, 0)
      locale pre = sisinon(c.pk, "◆ ", sisinon(c.fk_vers <> nul et c.fk_vers <> "", "→ ", "· "))
      CA_TEXTE(S, x + w * 0.03, yy + u * 0.5 + fs * 0.36, CA_TRONQUER(pre + c.nom, w * 0.55, fs), fs, sisinon(c.pk, "#FBBF24", T.texte), "start", c.pk, 1, faux)
      CA_TEXTE(S, x + w * 0.97, yy + u * 0.5 + fs * 0.36, CA_TRONQUER(sisinon(c.type_ = nul, "", c.type_), w * 0.4, fs * 0.85), fs * 0.85, T.texte2, "end", faux, 1, vrai)
      si u >= 40 et c.fk_vers <> nul et c.fk_vers <> ""
        CA_TEXTE(S, x + w * 0.06, yy + u * 0.5 + fs * 1.4, "référence " + c.fk_vers, fs * 0.7, "#94A3B8", "start", faux, 1, faux)
      finsi
    finsi
  suivant
retourner

&&
&& Liens agrégés au niveau visible
&&

fonction CA_REPRESENTANT(id)
  && ancêtre (ou soi) le plus profond qui est visible « fermé » à ce zoom
  locale nd = ST_NOEUD(id)
  si nd = nul
    retourner nul
  finsi
  locale ch = ST_CHEMIN(nd)
  locale z = STU.cam.z
  pour chaque x dans ch
    si x.w = nul
      retourner nul
    finsi
    si EST_CONTENEUR(x.genre) ou #x.enfants > 0
      si x.w * z < CA_SEUIL_OUVERTURE() + 90
        retourner x
      finsi
    sinon
      retourner x
    finsi
  suivant
retourner nd

procedure CA_AGREGER_LIENS(z, sel)
  && liens regroupés par paire de représentants visibles à ce zoom
  locale agr = {}
  locale ordre_ = {}
  locale reps = {}
  pour chaque l dans STU.liens
    locale ka = chaine(l.de)
    locale kb = chaine(l.vers)
    si reps[ka] = nul
      reps[ka] = sisinon(CA_REPRESENTANT(l.de) = nul, faux, CA_REPRESENTANT(l.de))
    finsi
    si reps[kb] = nul
      reps[kb] = sisinon(CA_REPRESENTANT(l.vers) = nul, faux, CA_REPRESENTANT(l.vers))
    finsi
    locale a = reps[ka]
    locale b = reps[kb]
    si a <> faux et b <> faux et a.id <> b.id
      locale k = a.id + ">" + b.id
      si agr[k] = nul
        agr[k] = {a = a, b = b, n = 0, natures = {}, cachee = vrai, touche_sel = faux}
        inserer(ordre_, k)
      finsi
      locale g = agr[k]
      g.n += 1
      g.natures[l.nature] = sisinon(g.natures[l.nature] = nul, 0, g.natures[l.nature]) + 1
      si non l.cachee
        g.cachee = faux
      finsi
      si sel <> nul et (l.de = sel ou l.vers = sel ou a.id = sel ou b.id = sel)
        g.touche_sel = vrai
        g.sens = sisinon(l.vers = sel ou b.id = sel, "amont", "aval")
      finsi
    finsi
  suivant
  STU.liens_agr = agr
  STU.liens_ordre = ordre_
retourner

procedure CA_LIENS(S, T, passe)
  locale z = STU.cam.z
  locale sel = STU.sel
  && l'agrégation ne dépend que du zoom et de la sélection : un simple déplacement la réutilise
  locale cle = chaine(z) + "|" + chaine(sel) + "|" + #STU.liens
  si STU.liens_cle <> cle ou STU.liens_agr = nul
    CA_AGREGER_LIENS(z, sel)
    STU.liens_cle = cle
  finsi
  locale agr = STU.liens_agr
  locale ordre_ = STU.liens_ordre
  locale nb = 0
  locale hors = 120
  pour chaque k dans ordre_
    locale g = agr[k]
    locale ax = SX(g.a.x + g.a.w / 2)
    locale ay = SY(g.a.y + g.a.h / 2)
    locale bx = SX(g.b.x + g.b.w / 2)
    locale by = SY(g.b.y + g.b.h / 2)
    && tracé seulement si le rectangle englobant de la courbe touche la fenêtre
    && (un lien qui traverse l'écran sans y avoir d'extrémité est donc conservé)
    locale visible = min(ax, bx) < STU.W + hors et max(ax, bx) > -hors et min(ay, by) < STU.H + hors et max(ay, by) > -hors
    locale a_dessiner = (passe = 1 et non g.touche_sel) ou (passe = 2 et g.touche_sel)
    si visible et nb < 700 et a_dessiner
      nb += 1
      && nature dominante
      locale dom = ""
      locale mx = 0
      pour chaque nat, c dans g.natures
        si c > mx
          mx = c
          dom = nat
        finsi
      suivant
      locale coul = COULEUR_NATURE(dom)
      locale op = 0.26
      locale ep = 1 + log(g.n + 1, 2) * 0.9
      si sel <> nul
        si g.touche_sel
          coul = sisinon(g.sens = "amont", T.amont, T.aval)
          op = 0.95
          ep = ep + 1.2
        sinon
          op = 0.08
        finsi
      finsi
      && points d'ancrage : bas de la source -> haut de la cible si elle est en dessous
      locale ah = g.a.h * z
      locale bh = g.b.h * z
      locale y1 = ay
      locale y2 = by
      si by > ay + ah / 2
        y1 = ay + ah / 2
        y2 = by - bh / 2
      sinonsi by < ay - ah / 2
        y1 = ay - ah / 2
        y2 = by + bh / 2
      finsi
      locale dy = (y2 - y1) * 0.5
      locale dx = 0
      si abs(y2 - y1) < 30
        dy = 0
        dx = (bx - ax) * 0.3
      finsi
      locale d = "M" + F1(ax) + " " + F1(y1) + "C" + F1(ax + dx) + " " + F1(y1 + dy) + " " + F1(bx - dx) + " " + F1(y2 - dy) + " " + F1(bx) + " " + F1(y2)
      inserer(S, "<path d='" + d + "' fill='none' stroke='" + coul + "' stroke-width='" + F1(ep) + "' stroke-opacity='" + chaine(op) + "'" + ;
              sisinon(g.cachee, " stroke-dasharray='6 4'", "") + sisinon(op > 0.2, " marker-end='url(#f)'", "") + "/>")
      && nombre de liens agrégés au milieu
      si g.n > 1 et op > 0.2 et (g.a.genre = "MODULE" ou g.a.genre = "SOUSMODULE" ou g.b.genre = "MODULE" ou g.b.genre = "SOUSMODULE")
        locale mx_ = (ax + bx) / 2
        locale my_ = (y1 + y2) / 2
        CA_CERCLE(S, mx_, my_, 9, T.fond2, 0.9, coul)
        CA_TEXTE(S, mx_, my_ + 3.5, chaine(g.n), 9.5, coul, "middle", vrai, 1, faux)
      finsi
    finsi
  suivant
retourner

&&
&& Habillage : fil d'Ariane, échelle des niveaux, zoom, mini-carte, légende
&&

procedure CA_ARIANE(S, T)
  locale x = 14
  locale y = 12
  locale ch = STU.chemin
  si #ch = 0
    retourner
  finsi
  locale morceaux = {}
  pour chaque nd dans ch
    inserer(morceaux, nd)
  suivant
  && largeur totale estimée
  locale l = 0
  pour chaque nd dans morceaux
    l += (#nd.nom + 4) * 7.2
  suivant
  CA_RECT(S, x - 6, y - 4, l + 12, 30, 15, T.carte, 0.78, T.bord, T.bord_op, 1)
  pour k = 1 a #morceaux
    locale nd = morceaux[k]
    locale txt = GENRE_INFO(nd.genre).ico + " " + nd.nom
    locale lw = (#txt + 1) * 7.2
    CA_TEXTE(S, x + 4, y + 16, txt, 12.5, sisinon(k = #morceaux, T.texte, T.texte2), "start", k = #morceaux, 1, faux)
    CA_ZONE("ariane", x, y - 4, lw, 30, nd.id)
    x += lw
    si k < #morceaux
      CA_TEXTE(S, x + 2, y + 16, "›", 13, T.texte3, "start", faux, 1, faux)
      x += 14
    finsi
  suivant
retourner

procedure CA_ECHELLE(S, T)
  && échelle verticale des 6 niveaux + boutons de zoom (à droite)
  locale x = STU.W - 46
  locale y = STU.H / 2 - 150
  CA_RECT(S, x - 8, y - 10, 46, 330, 20, T.carte, 0.78, T.bord, T.bord_op, 1)
  locale noms = NIVEAUX()
  pour k = 0 a 5
    locale cy = y + 14 + k * 34
    locale actif = STU.niveau = k
    CA_CERCLE(S, x + 15, cy, sisinon(actif, 11, 8), sisinon(actif, T.accent, T.texte3), sisinon(actif, 0.95, 0.35), nul)
    CA_TEXTE(S, x + 15, cy + 4, chaine(k), sisinon(actif, 11, 9.5), sisinon(actif, "#0B1020", T.texte), "middle", vrai, 1, faux)
    CA_ZONE("niveau", x - 8, cy - 15, 46, 30, k)
    si actif
      CA_RECT(S, x - 8 - 132, cy - 12, 124, 24, 12, T.carte, 0.86, T.accent, 0.5, 1)
      CA_TEXTE(S, x - 8 - 70, cy + 4, noms[k + 1], 11.5, T.texte, "middle", vrai, 1, faux)
    finsi
  suivant
  locale yb = y + 14 + 6 * 34 + 4
  pour chaque b dans {{"+", "zoom+"}, {"−", "zoom-"}, {"⌂", "global"}}
    CA_CERCLE(S, x + 15, yb, 12, T.verre, sisinon(T.sombre, 0.08, 0.7), T.bord)
    CA_TEXTE(S, x + 15, yb + 5, b[1], 15, T.texte, "middle", vrai, 1, faux)
    CA_ZONE("bouton", x + 1, yb - 14, 28, 28, b[2])
    yb += 30
  suivant
retourner

procedure CA_MINICARTE(S, T)
  locale r = STU.racine
  si r = nul
    retourner
  finsi
  locale mw = 196
  locale mh = mw * MONDE_H() / MONDE_L()
  locale mx = 14
  locale my = STU.H - mh - 16
  locale e = mw / MONDE_L()
  CA_RECT(S, mx - 6, my - 6, mw + 12, mh + 12, 12, T.carte, 0.82, T.bord, T.bord_op, 1)
  pour chaque m dans r.enfants
    CA_RECT(S, mx + m.x * e, my + m.y * e, m.w * e, m.h * e, 3, sisinon(m.couleur = nul, T.accent, m.couleur), 0.35, nul, 1, 0)
    pour chaque sm dans m.enfants
      CA_RECT(S, mx + sm.x * e, my + sm.y * e, sm.w * e, sm.h * e, 1.5, sisinon(m.couleur = nul, T.accent, m.couleur), 0.35, nul, 1, 0)
    suivant
  suivant
  && fenêtre visible
  locale a = CA_MONDE(0, 0)
  locale b = CA_MONDE(STU.W, STU.H)
  locale vx = BORNE(mx + a.x * e, mx - 4, mx + mw)
  locale vy = BORNE(my + a.y * e, my - 4, my + mh)
  locale vw = BORNE(mx + b.x * e, mx, mx + mw + 4) - vx
  locale vh = BORNE(my + b.y * e, my, my + mh + 4) - vy
  CA_RECT(S, vx, vy, max(3, vw), max(3, vh), 2, T.accent, 0.12, T.accent, 0.95, 1.5)
  CA_ZONE("minicarte", mx, my, mw, mh, nul)
retourner

procedure CA_LEGENDE(S, T)
  si non REG.liens
    retourner
  finsi
  locale x = 230
  locale y = STU.H - 26
  pour chaque l dans {{"lecture", "#60A5FA"}, {"écriture", "#F87171"}, {"appel", "#A78BFA"}, {"déclencheur", "#F472B6"}, {"E/S", "#FACC15"}, {"caché", "#94A3B8"}}
    inserer(S, "<line x1='" + x + "' y1='" + y + "' x2='" + (x + 18) + "' y2='" + y + "' stroke='" + l[2] + "' stroke-width='3'" + ;
            sisinon(l[1] = "caché", " stroke-dasharray='4 3'", "") + "/>")
    CA_TEXTE(S, x + 22, y + 4, l[1], 11, T.texte2, "start", faux, 1, faux)
    x += 30 + #l[1] * 6.6
  suivant
retourner

&&
&& Souris et clavier
&&

fonction CA_TOUCHE_UI(px, py)
  pour k = #STU.ui a 1 pas -1
    locale z = STU.ui[k]
    si px >= z.x et px <= z.x + z.w et py >= z.y et py <= z.y + z.h
      retourner z
    finsi
  suivant
retourner nul

fonction CA_TOUCHE(px, py)
  && élément le plus profond sous le pointeur (blocs compris)
  pour k = #STU.vis a 1 pas -1
    locale v = STU.vis[k]
    si px >= v.x et px <= v.x + v.w et py >= v.y et py <= v.y + v.h
      retourner v
    finsi
  suivant
retourner nul

procedure CA_MOLETTE(ev)
  EV_SCENE(W.carte, ev)
  locale dy = sisinon(ev.dy = nul, 0, ev.dy)
  locale dx = sisinon(ev.dx = nul, 0, ev.dx)
  locale px = sisinon(ev.x = nul, STU.souris.x, ev.x)
  locale py = sisinon(ev.y = nul, STU.souris.y, ev.y)
  si VUE_ACTIVE() <> 1
    retourner
  finsi
  si dy <> 0
    CA_ZOOM(1.18 ^ dy, px, py)
  sinonsi dx <> 0
    STU.cam.cx -= dx * 40 / STU.cam.z
    STU.sale = vrai
  finsi
retourner

procedure CA_BAS(ev)
  EV_SCENE(W.carte, ev)
  W.carte:focus()
  STU.drag = {x = ev.x, y = ev.y, cx = STU.cam.cx, cy = STU.cam.cy, bouge = faux, bouton = ev.bouton}
  STU.anim = nul
  fen.suivisouris = vrai
retourner

procedure CA_DEPLACE(ev)
  EV_SCENE(W.carte, ev)
  STU.souris = {x = ev.x, y = ev.y}
  si STU.drag <> nul
    locale dx = ev.x - STU.drag.x
    locale dy = ev.y - STU.drag.y
    si abs(dx) + abs(dy) > 4
      STU.drag.bouge = vrai
    finsi
    si STU.drag.bouge
      STU.cam.cx = STU.drag.cx - dx / STU.cam.z
      STU.cam.cy = STU.drag.cy - dy / STU.cam.z
      STU.sale = vrai
    finsi
    retourner
  finsi
  && survol
  locale v = CA_TOUCHE(ev.x, ev.y)
  locale id = sisinon(v = nul, nul, v.id)
  si id <> STU.survol
    STU.survol = id
    STU.sale = vrai
    si v <> nul
      locale nd = ST_NOEUD(id)
      si nd <> nul
        STATUT(GENRE_INFO(nd.genre).lib + " " + nd.nom + sisinon(nd.module = nul, "", " · " + nd.module) + ;
               sisinon(nd.entrant = nul, "", " · " + nd.entrant + " amont / " + sisinon(nd.sortant = nul, 0, nd.sortant) + " aval"))
      finsi
    finsi
  finsi
retourner

procedure CA_HAUT(ev)
  EV_SCENE(W.carte, ev)
  fen.suivisouris = faux
  locale d = STU.drag
  STU.drag = nul
  si d <> nul et d.bouge
    && position finale (les déplacements peuvent être traités dans le désordre)
    STU.cam.cx = d.cx - (ev.x - d.x) / STU.cam.z
    STU.cam.cy = d.cy - (ev.y - d.y) / STU.cam.z
    STU.sale = vrai
  finsi
  si d = nul ou d.bouge
    TRACER_ARIANE()
    retourner
  finsi
  && clic simple
  locale z = CA_TOUCHE_UI(ev.x, ev.y)
  si z <> nul
    CA_ACTION_UI(z, ev)
    retourner
  finsi
  locale v = CA_TOUCHE(ev.x, ev.y)
  si v = nul
    STU.sel = nul
    STU.sel_bloc = nul
  sinon
    STU.sel = v.id
    STU.sel_bloc = sisinon(v.genre = "bloc", v.bloc, nul)
  finsi
  STU.sale = vrai
  SELECTION_CHANGEE()
retourner

procedure CA_ACTION_UI(z, ev)
  faire cas
  cas z.genre = "accueil"
    faire cas
    cas z.d = "demo"
      CMD_DEMO(nul)
    cas z.d = "importer"
      CMD_IMPORTER(nul)
    cas z.d = "projet"
      CMD_OUVRIR_PROJET(nul)
    fincas
  cas z.genre = "ariane"
    CA_VOLER(CA_CADRAGE(ST_NOEUD(z.d), 0.94))
  cas z.genre = "niveau"
    CA_NIVEAU(z.d)
  cas z.genre = "bouton"
    faire cas
    cas z.d = "zoom+"
      CA_ZOOM_ANIME(1.6)
    cas z.d = "zoom-"
      CA_ZOOM_ANIME(1 / 1.6)
    cas z.d = "global"
      CA_GLOBAL()
    fincas
  cas z.genre = "minicarte"
    locale e = 196 / MONDE_L()
    CA_VOLER({cx = (ev.x - z.x) / e, cy = (ev.y - z.y) / e, z = STU.cam.z})
  fincas
retourner

procedure CA_ZOOM_ANIME(f)
  CA_VOLER({cx = STU.cam.cx, cy = STU.cam.cy, z = BORNE(STU.cam.z * f, CA_ZMIN(), 5000000)})
retourner

procedure CA_DOUBLE(ev)
  EV_SCENE(W.carte, ev)
  si CA_TOUCHE_UI(ev.x, ev.y) <> nul
    retourner
  finsi
  locale v = CA_TOUCHE(ev.x, ev.y)
  si v = nul
    retourner
  finsi
  locale nd = ST_NOEUD(v.id)
  si nd = nul
    retourner
  finsi
  STU.sel = nd.id
  si v.genre = "bloc"
    && un appel de procédure ou de fonction mène à la routine appelée (navigation fractale)
    locale M = ST_MODELE(nd.id)
    locale e = M.index[chaine(v.bloc)]
    si e <> nul et (e.noeud.genre = "CALL_PROC" ou e.noeud.genre = "CALL_FUNC")
      locale cible = CA_ROUTINE(e.noeud)
      si cible <> nul
        CA_ALLER(cible.id, vrai)
        retourner
      finsi
    finsi
    ED_OUVRIR(nd.id, v.bloc)
    retourner
  finsi
  si EST_CONTENEUR(nd.genre) ou #nd.enfants > 0
    CA_VOLER(CA_CADRAGE(nd, 0.94))
  sinonsi nd.a_code et (ST_DOSSIER_INTELLIGENT(nd) ou nd.w * STU.cam.z >= 300)
    && dossier intelligent (ou objet déjà ouvert) : ses blocs dans une nouvelle vue graphique
    ED_OUVRIR(nd.id, nul)
  sinon
    CA_VOLER(CA_CADRAGE(nd, 0.85))
  finsi
  SELECTION_CHANGEE()
retourner

fonction CA_ROUTINE(bloc)
  locale nom = sisinon(bloc.genre = "CALL_PROC", bloc.props.procedure, bloc.props.fonction)
  si nom = nul
    retourner nul
  finsi
  locale n = majuscule(DERNIERE_PARTIE(nom))
  pour chaque k, nd dans STU.n
    si majuscule(nd.nom) = n et (nd.genre = "PROCEDURE" ou nd.genre = "FONCTION")
      retourner nd
    finsi
  suivant
retourner nul

procedure CA_CLIC_DROIT(ev)
  EV_SCENE(W.carte, ev)
  locale v = CA_TOUCHE(ev.x, ev.y)
  si v = nul
    retourner
  finsi
  STU.sel = v.id
  STU.sel_bloc = sisinon(v.genre = "bloc", v.bloc, nul)
  STU.sale = vrai
  SELECTION_CHANGEE()
  locale nd = ST_NOEUD(v.id)
  si EST_CONTENEUR(nd.genre)
    W.carte:menucontextuel("Entrer", "Réseau de dépendances", "Documenter (IA)", "Schéma fonctionnel", "-", "Centrer")
  sinon
    W.carte:menucontextuel("Ouvrir l'éditeur", "Réseau de dépendances", "Expliquer (IA)", "Documenter (IA)", "Dépendances cachées", "-", "Centrer")
  finsi
retourner

procedure CA_MENU_CHOIX(ev)
  locale c = ev.texte
  locale nd = ST_NOEUD(STU.sel)
  si nd = nul ou c = nul
    retourner
  finsi
  faire cas
  cas c = "Entrer" ou c = "Centrer"
    CA_VOLER(CA_CADRAGE(nd, sisinon(c = "Entrer", 0.94, 0.4)))
  cas c = "Ouvrir l'éditeur"
    ED_OUVRIR(nd.id, STU.sel_bloc)
  cas c = "Réseau de dépendances"
    RE_MONTRER(nd.id)
  cas c = "Expliquer (IA)"
    IA_PANNEAU_ACTION("expliquer", nd.id)
  cas c = "Documenter (IA)"
    IA_PANNEAU_ACTION("documenter", nd.id)
  cas c = "Dépendances cachées"
    IA_PANNEAU_ACTION("cachees", nd.id)
  cas c = "Schéma fonctionnel"
    CMD_SCHEMA(nul)
  fincas
retourner

procedure CA_CLAVIER(ev)
  locale K = TOUCHES()
  locale t = ev.touche
  locale pas = 80 / STU.cam.z
  faire cas
  cas t = K.gauche
    STU.cam.cx -= pas
    STU.sale = vrai
  cas t = K.droite
    STU.cam.cx += pas
    STU.sale = vrai
  cas t = K.haut
    STU.cam.cy -= pas
    STU.sale = vrai
  cas t = K.bas
    STU.cam.cy += pas
    STU.sale = vrai
  cas t = 43 ou t = 61 ou t = 1073741911
    CA_ZOOM_ANIME(1.5)
  cas t = 45 ou t = 1073741910
    CA_ZOOM_ANIME(1 / 1.5)
  cas t = K.debut
    CA_GLOBAL()
  cas t = K.entree ou t = K.pave_entree
    locale nd = ST_NOEUD(STU.sel)
    si nd <> nul
      si EST_CONTENEUR(nd.genre)
        CA_VOLER(CA_CADRAGE(nd, 0.94))
      sinonsi nd.a_code
        ED_OUVRIR(nd.id, STU.sel_bloc)
      sinon
        CA_VOLER(CA_CADRAGE(nd, 0.85))
      finsi
    finsi
  cas t = K.echap ou t = K.retour
    && remonter d'un niveau
    CA_CALCULER_NIVEAU()
    si #STU.chemin >= 2
      CA_VOLER(CA_CADRAGE(STU.chemin[#STU.chemin - 1], 0.94))
    sinon
      CA_GLOBAL()
    finsi
  fincas
retourner
