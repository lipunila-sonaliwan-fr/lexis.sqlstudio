&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : modèle en mémoire et disposition fractale.
&&
&& STU.n["id"]       nœud {id, parent, niveau, genre, nom, …, enfants, x, y, w, h (coordonnées monde)}
&& STU.sortants["id"] / STU.entrants["id"]   liens {de, vers, nature, cachee}
&& STU.blocs["id"]   modèle de blocs d'un objet (calculé à la demande, voir blocs.prg)
&&
&& Disposition : chaque conteneur range ses enfants dans sa propre surface (une grille,
&& des bandes par couche pour les objets SQL : API → procédures → fonctions → vues → tables) ;
&& la profondeur est illimitée (un package contient des routines, une routine des blocs…).

fonction MONDE_L()
retourner 1600

fonction MONDE_H()
retourner 1000

procedure ST_CHARGER()
  STU.n = {}
  STU.sortants = {}
  STU.entrants = {}
  STU.liens = {}
  STU.blocs = {}
  STU.colonnes = {}
  STU.racine = nul
  STU.liens_cle = nul
  locale rs = requete("select id, parent, niveau, genre, nom, sch, titre, module, sousmodule, dialecte, description, lignes_code, " + ;
                      "complexite, nb_lignes, entrant, sortant, statut, couche, ordre, couleur, definition is not null as a_code " + ;
                      "from noeuds order by niveau, couche, nom")
  pour chaque r dans rs
    r.enfants = {}
    r.ouvert_force = faux
    STU.n[chaine(r.id)] = r
  suivant
  pour chaque r dans rs
    si r.parent = nul
      si STU.racine = nul ou r.genre = "ENTREPRISE"
        STU.racine = r
      finsi
    sinon
      locale p = STU.n[chaine(r.parent)]
      si p <> nul
        inserer(p.enfants, r)
      finsi
    finsi
  suivant
  && couleurs des modules
  si STU.racine <> nul
    locale palette = COULEURS_MODULES()
    pour k = 1 a #STU.racine.enfants
      locale m = STU.racine.enfants[k]
      si m.couleur = nul ou m.couleur = ""
        && couleur stable : elle dépend du nom du module, pas de sa place
        locale h = 0
        pour chaque c dans caracteres(m.nom)
          h = (h * 31 + code(c)) % 100003
        suivant
        m.couleur = palette[(h % #palette) + 1]
      finsi
      ST_PROPAGER_COULEUR(m, m.couleur)
    suivant
  finsi
  pour chaque l dans requete("select distinct de, vers, nature, coalesce(cachee, false) as cachee from liens")
    inserer(STU.liens, l)
    locale a = chaine(l.de)
    locale b = chaine(l.vers)
    si STU.sortants[a] = nul
      STU.sortants[a] = {}
    finsi
    si STU.entrants[b] = nul
      STU.entrants[b] = {}
    finsi
    inserer(STU.sortants[a], l)
    inserer(STU.entrants[b], l)
  suivant
  si STU.racine <> nul
    ST_DISPOSER(STU.racine, 0, 0, MONDE_L(), MONDE_H())
  finsi
retourner

procedure ST_PROPAGER_COULEUR(nd, c)
  pour chaque e dans nd.enfants
    e.couleur_module = c
    ST_PROPAGER_COULEUR(e, c)
  suivant
retourner

fonction ST_NOEUD(id)
  si id = nul
    retourner nul
  finsi
retourner STU.n[chaine(id)]

fonction ST_SORTANTS(id)
  locale l = STU.sortants[chaine(id)]
retourner sisinon(l = nul, {}, l)

fonction ST_ENTRANTS(id)
  locale l = STU.entrants[chaine(id)]
retourner sisinon(l = nul, {}, l)

fonction ST_CHEMIN(nd)
  && racine … nœud
  locale c = {}
  locale x = nd
  tantque x <> nul
    inserer(c, x, 1)
    x = ST_NOEUD(x.parent)
  fintantque
retourner c

fonction ST_DEFINITION(id)
retourner valeursql("select definition from noeuds where id = ?", id)

fonction ST_COLONNES(id)
  locale k = chaine(id)
  si STU.colonnes[k] = nul
    STU.colonnes[k] = requete("select nom, type_, pk, fk_vers, nullable from colonnes where noeud = ? order by ordre", id)
  finsi
retourner STU.colonnes[k]

fonction ST_MODELE(id)
  && modèle de blocs d'un objet (mis en cache)
  locale k = chaine(id)
  si STU.blocs[k] <> nul
    retourner STU.blocs[k]
  finsi
  locale nd = ST_NOEUD(id)
  locale def = ST_DEFINITION(id)
  locale M = nul
  si def <> nul et def <> ""
    essayer
      M = BL_ANALYSER(def, sisinon(nd = nul ou nd.dialecte = nul, "tsql", nd.dialecte))
    capturer e
      M = {entete = nul, corps = {{genre = "SQL", props = {}, sql = def, comm = {}}}, dialecte = "tsql", commentaire = {}, erreurs = {chaine(e)}}
      BL_NUMEROTER(M)
    finessayer
  sinon
    M = {entete = nul, corps = {}, dialecte = sisinon(nd = nul ou nd.dialecte = nul, "tsql", nd.dialecte), commentaire = {}, erreurs = {}}
    BL_NUMEROTER(M)
  finsi
  STU.blocs[k] = M
retourner M

fonction ST_DOSSIER_INTELLIGENT(nd)
  && une procédure complexe s'affiche comme un dossier (double-clic : ses blocs dans une vue)
  si nd = nul
    retourner faux
  finsi
  locale g = nd.genre
retourner (g = "PROCEDURE" ou g = "FONCTION" ou g = "DECLENCHEUR" ou g = "JOB" ou g = "ETL") et ;
          ((nd.complexite <> nul et nd.complexite >= 5) ou (nd.lignes_code <> nul et nd.lignes_code >= 40))

fonction ST_A_STATUT(nd, cle)
  si nd = nul ou nd.statut = nul
    retourner faux
  finsi
retourner contient(decouper(nd.statut, ","), cle)

&&
&& Disposition
&&

fonction ST_ASPECT()
retourner 1.55

procedure ST_DISPOSER(nd, x, y, w, h)
  nd.x = x
  nd.y = y
  nd.w = w
  nd.h = h
  locale n = #nd.enfants
  si n = 0
    retourner
  finsi
  && zone intérieure : en-tête en haut, marges proportionnelles
  locale marge = w * 0.03
  locale tete = h * sisinon(nd.genre = "ENTREPRISE", 0.09, 0.15)
  locale ix = x + marge
  locale iy = y + tete
  locale iw = w - 2 * marge
  locale ih = h - tete - marge
  si nd.genre = "SOUSMODULE" ou nd.genre = "PAQUETAGE"
    ST_DISPOSER_COUCHES(nd, ix, iy, iw, ih)
  sinon
    ST_DISPOSER_GRILLE(nd.enfants, ix, iy, iw, ih)
  finsi
retourner

procedure ST_DISPOSER_GRILLE(enfants, x, y, w, h)
  locale n = #enfants
  locale a = ST_ASPECT()
  locale meilleur = 0
  locale cols = 1
  pour c = 1 a n
    locale r = plafond(n / c)
    locale cw = min(w / c, (h / r) * a)
    si cw > meilleur
      meilleur = cw
      cols = c
    finsi
  suivant
  locale lignes_ = plafond(n / cols)
  locale cw = meilleur
  locale ch = cw / a
  locale gx = (w - cols * cw) / 2
  locale gy = (h - lignes_ * ch) / 2
  pour k = 1 a n
    locale c = (k - 1) % cols
    locale r = entier((k - 1) / cols)
    locale ecart = cw * 0.06
    ST_DISPOSER(enfants[k], x + gx + c * cw + ecart / 2, y + gy + r * ch + ecart / 2, cw - ecart, ch - ecart)
  suivant
retourner

procedure ST_DISPOSER_COUCHES(nd, x, y, w, h)
  && bandes horizontales par couche (haut en bas) ; libellé de bande à gauche
  locale par = {}
  locale ordre_ = {}
  pour chaque e dans nd.enfants
    locale c = sisinon(e.couche = nul ou e.couche = 0, 5, e.couche)
    si par[chaine(c)] = nul
      par[chaine(c)] = {}
      inserer(ordre_, c)
    finsi
    inserer(par[chaine(c)], e)
  suivant
  trier(ordre_)
  locale lab = w * 0.09
  locale lw = w - lab
  locale a = ST_ASPECT()
  locale nmax = 1
  pour chaque c dans ordre_
    nmax = max(nmax, #par[chaine(c)])
  suivant
  locale meilleur = 0
  locale cols = 1
  pour c = 1 a nmax
    locale rangs = 0
    pour chaque cc dans ordre_
      rangs += plafond(#par[chaine(cc)] / c)
    suivant
    && un petit intervalle entre bandes
    locale cw = min(lw / c, (h / (rangs + (#ordre_ - 1) * 0.25)) * a)
    si cw > meilleur
      meilleur = cw
      cols = c
    finsi
  suivant
  locale cw = meilleur
  locale ch = cw / a
  locale total = 0
  pour chaque cc dans ordre_
    total += plafond(#par[chaine(cc)] / cols) * ch
  suivant
  total += (#ordre_ - 1) * ch * 0.25
  locale yy = y + (h - total) / 2
  nd.bandes = {}
  pour chaque cc dans ordre_
    locale liste = par[chaine(cc)]
    locale rangs = plafond(#liste / cols)
    inserer(nd.bandes, {couche = cc, y = yy, h = rangs * ch, x = x, lab = lab})
    locale nb_cols = min(cols, #liste)
    locale gx = x + lab + (lw - nb_cols * cw) / 2
    pour k = 1 a #liste
      locale c = (k - 1) % cols
      locale r = entier((k - 1) / cols)
      locale ecart = cw * 0.08
      ST_DISPOSER(liste[k], gx + c * cw + ecart / 2, yy + r * ch + ecart / 2, cw - ecart, ch - ecart)
    suivant
    yy += rangs * ch + ch * 0.25
  suivant
retourner

fonction ST_LIBELLE_COUCHE(c)
  pour chaque x dans COUCHES()
    si x.n = c
      retourner x.lib
    finsi
  suivant
retourner ""

&&
&& Statistiques d'un conteneur (cartes fermées)
&&

fonction ST_STATS(nd)
  && {genres = {genre -> nombre}, objets, alertes}
  si nd.stats <> nul
    retourner nd.stats
  finsi
  locale s = {genres = {}, objets = 0, alertes = 0, cycles = 0, morts = 0}
  ST_STATS_REC(nd, s)
  nd.stats = s
retourner s

procedure ST_STATS_REC(nd, s)
  pour chaque e dans nd.enfants
    si non EST_CONTENEUR(e.genre) ou e.genre = "PAQUETAGE"
      s.objets += 1
      s.genres[e.genre] = sisinon(s.genres[e.genre] = nul, 0, s.genres[e.genre]) + 1
      si e.statut <> nul et e.statut <> ""
        s.alertes += 1
      finsi
      si ST_A_STATUT(e, "cycle")
        s.cycles += 1
      finsi
      si ST_A_STATUT(e, "mort")
        s.morts += 1
      finsi
    finsi
    ST_STATS_REC(e, s)
  suivant
retourner

fonction ST_RECHERCHER(texte_, max_)
  && nœuds dont le nom contient le texte (les plus courts d'abord)
  locale r = {}
  si texte_ = nul ou rogner(texte_) = ""
    retourner r
  finsi
  locale q = majuscule(rogner(texte_))
  pour chaque k, nd dans STU.n
    si contient(majuscule(nd.nom), q) ou (nd.module <> nul et majuscule(nd.genre) = q)
      inserer(r, nd)
    finsi
  suivant
  trier(r, @ST_TRI_PERTINENCE)
  si #r > max_
    locale c = {}
    pour i = 1 a max_
      inserer(c, r[i])
    suivant
    retourner c
  finsi
retourner r

fonction ST_TRI_PERTINENCE(a, b)
  si #a.nom <> #b.nom
    retourner #a.nom < #b.nom
  finsi
retourner a.nom < b.nom
