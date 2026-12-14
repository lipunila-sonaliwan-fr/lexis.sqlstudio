&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : analyses du patrimoine.
&&
&&   dépendances cachées   SQL dynamique (chaînes), déclencheurs implicites (écrire dans une table
&&                         qui porte un déclencheur revient à l'appeler)
&&   cycles                composantes fortement connexes du graphe des appels (Tarjan, itératif)
&&   code mort             instructions inaccessibles après RETURN / RAISE, conditions constantes,
&&                         boucles jamais exécutées, blocs vides, variables déclarées jamais lues
&&   inutilisés            procédures et fonctions inaccessibles depuis les points d'entrée (API,
&&                         jobs, flux ETL, connecteurs, déclencheurs) ; tables et vues sans lecteur
&&   complexité            complexité cyclomatique tirée des blocs
&& Les constats vont dans la table « constats » ; le statut de chaque nœud les résume (badges de la carte).

procedure AN_ANALYSER()
  AN_DECLENCHEURS_IMPLICITES()
  requete("update noeuds set entrant = coalesce((select count(distinct l.de) from liens l where l.vers = noeuds.id and l.de <> noeuds.id), 0), " + ;
          "sortant = coalesce((select count(distinct l.vers) from liens l where l.de = noeuds.id and l.vers <> noeuds.id), 0)")
  requete("delete from constats")
  locale statut = {}
  AN_CODE(statut)
  AN_CYCLES(statut)
  AN_INUTILISES(statut)
  AN_CACHEES(statut)
  && statut : résumé des constats
  locale maj = {}
  pour chaque k, v dans statut
    inserer(maj, {ID = valeur(k), STATUT = joindre(clefs(v), ",")})
  suivant
  requete("update noeuds set statut = null")
  si #maj > 0
    requete("update noeuds set statut = u.statut from (select unnest(from_json(?, '[{" + car(34) + "ID" + car(34) + ":" + car(34) + "INTEGER" + car(34) + ;
            "," + car(34) + "STATUT" + car(34) + ":" + car(34) + "VARCHAR" + car(34) + "}]'), recursive := true)) u where noeuds.id = u.id", json(maj))
  finsi
retourner

procedure AN_MARQUER(statut, id, cle)
  locale k = chaine(id)
  si statut[k] = nul
    statut[k] = {}
  finsi
  statut[k][cle] = vrai
retourner

procedure AN_CONSTAT(id, genre_, niveau, message, detail)
  requete("insert into constats values (?, ?, ?, ?, ?)", id, genre_, niveau, message, sisinon(detail = nul, "", detail))
retourner

procedure AN_DECLENCHEURS_IMPLICITES()
  requete("delete from liens where origine = 'déclencheur implicite'")
  requete("insert into liens select distinct w.de, t.de, 'DECLENCHEUR', true, 'déclencheur implicite', null from liens w " + ;
          "join liens t on t.vers = w.vers and t.nature = 'DECLENCHEUR' join noeuds n on n.id = t.de and n.genre = 'DECLENCHEUR' " + ;
          "where w.nature in ('INSERT', 'UPDATE', 'DELETE', 'MERGE') and w.de <> t.de " + ;
          "and not exists (select 1 from liens x where x.de = w.de and x.vers = t.de and x.nature = 'DECLENCHEUR')")
retourner

&&
&& Code : complexité et code mort (à partir des blocs)
&&

procedure AN_CODE(statut)
  locale objs = requete("select id, nom, genre, dialecte from noeuds where definition is not null and niveau >= 3")
  locale maj = {}
  locale k = 1
  tantque k <= #objs
    locale sous = {}
    locale fin_ = min(#objs, k + 199)
    pour j = k a fin_
      inserer(sous, objs[j].id)
    suivant
    locale par = BL_JETONS_NOEUDS(sous)
    pour j = k a fin_
      locale o = objs[j]
      locale toks = par[chaine(o.id)]
      si toks <> nul
        essayer
          locale M = BL_ANALYSER_JETONS(toks, sisinon(o.dialecte = nul, "tsql", o.dialecte))
          locale cx = 1 + BL_COMPLEXITE(M.corps)
          inserer(maj, {ID = o.id, COMPLEXITE = cx})
          si cx >= 15
            AN_CONSTAT(o.id, "complexité", "avertissement", "Complexité cyclomatique élevée (" + cx + ")", ;
                       "Découper la routine en sous-procédures ; chaque décision ajoute un chemin à tester.")
            AN_MARQUER(statut, o.id, "complexe")
          finsi
          locale morts = {}
          AN_MORT_LISTE(M.corps, morts)
          AN_VARIABLES_INUTILES(M, toks, morts)
          pour chaque mm dans morts
            AN_CONSTAT(o.id, "code mort", "avertissement", mm.message, mm.detail)
          suivant
          si #morts > 0
            AN_MARQUER(statut, o.id, "mort")
          finsi
        capturer e
          AN_CONSTAT(o.id, "analyse", "info", "Code partiellement analysé : " + COURT(chaine(e), 120), "")
        finessayer
      finsi
    suivant
    k = fin_ + 1
  fintantque
  si #maj > 0
    requete("update noeuds set complexite = u.complexite from (select unnest(from_json(?, '[{" + car(34) + "ID" + car(34) + ":" + car(34) + "INTEGER" + car(34) + ;
            "," + car(34) + "COMPLEXITE" + car(34) + ":" + car(34) + "INTEGER" + car(34) + "}]'), recursive := true)) u where noeuds.id = u.id", json(maj))
  finsi
retourner

fonction AN_COND_NORMALE(c)
  si c = nul
    retourner ""
  finsi
retourner majuscule(remplacertexte(remplacertexte(remplacertexte(BL_SANS_PARENTHESES(c), " ", ""), "(", ""), ")", ""))

fonction AN_FAUX(c)
  locale n = AN_COND_NORMALE(c)
retourner n = "1=0" ou n = "0=1" ou n = "1=2" ou n = "2=1" ou n = "FALSE" ou n = "1<>1" ou n = "0<>0"

fonction AN_VRAI(c)
  locale n = AN_COND_NORMALE(c)
retourner n = "1=1" ou n = "TRUE" ou n = "0=0"

procedure AN_MORT_LISTE(liste, morts)
  locale fini = faux
  pour chaque nd dans liste
    si fini
      inserer(morts, {message = "Instruction inaccessible (après un RETURN ou une erreur levée)" + sisinon(nd.l1 = nul, "", " ligne " + nd.l1), ;
                      detail = BL_TITRE(nd)})
      sortir
    finsi
    locale g = nd.genre
    si g = "RETURN" et nd.props.valeur <> "SUSPEND"
      fini = vrai
    finsi
    si g = "RAISE" et non commencepar(majuscule(sisinon(nd.sql = nul, "", nd.sql)), "RAISERROR")
      && THROW / EXCEPTION / RAISE EXCEPTION interrompent la routine (RAISERROR non)
      fini = vrai
    finsi
    si g = "IF"
      si AN_FAUX(nd.props.condition) et #nd.alors > 0
        inserer(morts, {message = "Branche ALORS jamais exécutée : condition toujours fausse" + sisinon(nd.l1 = nul, "", " ligne " + nd.l1), detail = nd.props.condition})
      finsi
      si AN_VRAI(nd.props.condition) et #nd.sinon > 0
        inserer(morts, {message = "Branche SINON jamais exécutée : condition toujours vraie" + sisinon(nd.l1 = nul, "", " ligne " + nd.l1), detail = nd.props.condition})
      finsi
      si #nd.alors = 0 et #nd.sinon = 0
        inserer(morts, {message = "Test sans effet (branches vides)" + sisinon(nd.l1 = nul, "", " ligne " + nd.l1), detail = nd.props.condition})
      finsi
    finsi
    si (g = "WHILE") et AN_FAUX(nd.props.condition)
      inserer(morts, {message = "Boucle jamais exécutée : condition toujours fausse" + sisinon(nd.l1 = nul, "", " ligne " + nd.l1), detail = nd.props.condition})
    finsi
    pour chaque sl dans BL_SOUS_LISTES(nd)
      AN_MORT_LISTE(sl.liste, morts)
    suivant
  suivant
retourner

procedure AN_VARIABLES_INUTILES(M, toks, morts)
  && variable déclarée (DECLARE) qui n'apparaît qu'une fois dans le code
  locale compte = {}
  pour chaque tk dans toks
    si tk.k = "V" ou tk.k = "W"
      locale n = majuscule(remplacertexte(remplacertexte(tk.o, "@", ""), ":", ""))
      compte[n] = sisinon(compte[n] = nul, 0, compte[n]) + 1
    finsi
  suivant
  pour chaque k, e dans M.index
    locale nd = e.noeud
    si nd.genre = "DECLARE" et nd.props.curseur = nul et nd.props.variables <> nul
      pour chaque morceau dans BL_MORCEAUX(nd.props.variables)
        locale nomv = rogner(morceau)
        locale p = position(" ", nomv)
        si p > 0
          nomv = gauche(nomv, p - 1)
        finsi
        locale nv = majuscule(remplacertexte(remplacertexte(nomv, "@", ""), ":", ""))
        si nv <> "" et nv <> "VARIABLE" et compte[nv] <> nul et compte[nv] <= 1
          inserer(morts, {message = "Variable déclarée mais jamais utilisée : " + nomv, detail = "ligne " + sisinon(nd.l1 = nul, "?", nd.l1)})
        finsi
      suivant
    finsi
  suivant
retourner

&&
&& Cycles d'appels (Tarjan itératif)
&&

procedure AN_CYCLES(statut)
  locale adj = {}
  locale noeuds_ = {}
  pour chaque l dans requete("select distinct de, vers from liens where nature in ('EXEC', 'APPEL', 'DECLENCHEUR')")
    locale a = chaine(l.de)
    si adj[a] = nul
      adj[a] = {}
      inserer(noeuds_, a)
    finsi
    inserer(adj[a], chaine(l.vers))
    si adj[chaine(l.vers)] = nul
      adj[chaine(l.vers)] = {}
      inserer(noeuds_, chaine(l.vers))
    finsi
  suivant
  locale index_ = {}
  locale bas_ = {}
  locale surpile = {}
  locale pile = {}
  locale compteur = 0
  locale composantes = {}
  pour chaque depart dans noeuds_
    si index_[depart] = nul
      && pile d'exploration : {noeud, position dans ses successeurs}
      locale travail = {{v = depart, i = 0}}
      index_[depart] = compteur
      bas_[depart] = compteur
      compteur += 1
      inserer(pile, depart)
      surpile[depart] = vrai
      tantque #travail > 0
        locale cadre = travail[#travail]
        locale v = cadre.v
        locale succ = adj[v]
        si cadre.i < #succ
          cadre.i += 1
          locale w = succ[cadre.i]
          si index_[w] = nul
            index_[w] = compteur
            bas_[w] = compteur
            compteur += 1
            inserer(pile, w)
            surpile[w] = vrai
            inserer(travail, {v = w, i = 0})
          sinonsi surpile[w] = vrai
            bas_[v] = min(bas_[v], index_[w])
          finsi
        sinon
          si bas_[v] = index_[v]
            locale comp = {}
            locale x = ""
            tantque x <> v
              x = retirer(pile)
              surpile[x] = faux
              inserer(comp, x)
            fintantque
            inserer(composantes, comp)
          finsi
          retirer(travail)
          si #travail > 0
            locale parent = travail[#travail].v
            bas_[parent] = min(bas_[parent], bas_[v])
          finsi
        finsi
      fintantque
    finsi
  suivant
  pour chaque comp dans composantes
    locale cyclique = #comp > 1
    si #comp = 1
      pour chaque w dans adj[comp[1]]
        si w = comp[1]
          cyclique = vrai
        finsi
      suivant
    finsi
    si cyclique
      locale noms = {}
      pour chaque x dans comp
        inserer(noms, sisinon(valeursql("select nom from noeuds where id = ?", valeur(x)) = nul, x, valeursql("select nom from noeuds where id = ?", valeur(x))))
      suivant
      pour chaque x dans comp
        AN_CONSTAT(valeur(x), "cycle", "erreur", sisinon(#comp = 1, "Récursion directe", "Cycle d'appels entre " + #comp + " objets"), joindre(noms, " → ") + " → " + noms[1])
        AN_MARQUER(statut, valeur(x), "cycle")
      suivant
    finsi
  suivant
retourner

&&
&& Objets inutilisés
&&

procedure AN_INUTILISES(statut)
  locale entrees = requete("select id from noeuds where genre in ('API', 'JOB', 'ETL', 'CONNECTEUR', 'DECLENCHEUR')")
  locale adj = {}
  pour chaque l dans requete("select distinct de, vers from liens")
    locale a = chaine(l.de)
    si adj[a] = nul
      adj[a] = {}
    finsi
    inserer(adj[a], chaine(l.vers))
  suivant
  locale avec_entrees = valeursql("select count(*) from noeuds where genre in ('API', 'JOB', 'ETL', 'CONNECTEUR')") > 0
  locale atteint = {}
  locale file_ = {}
  pour chaque e dans entrees
    atteint[chaine(e.id)] = vrai
    inserer(file_, chaine(e.id))
  suivant
  locale i = 1
  tantque i <= #file_
    pour chaque w dans sisinon(adj[file_[i]] = nul, {}, adj[file_[i]])
      si atteint[w] = nul
        atteint[w] = vrai
        inserer(file_, w)
      finsi
    suivant
    i += 1
  fintantque
  pour chaque r dans requete("select id, genre, nom, entrant from noeuds where genre in ('PROCEDURE', 'FONCTION')")
    si avec_entrees et atteint[chaine(r.id)] = nul
      AN_CONSTAT(r.id, "inutilisé", "avertissement", "Inaccessible depuis les points d'entrée (API, jobs, flux, déclencheurs)", ;
                 sisinon(r.entrant > 0, "appelée seulement par d'autres objets inaccessibles", "aucun appelant connu"))
      AN_MARQUER(statut, r.id, "inutilise")
    sinonsi non avec_entrees et r.entrant = 0
      AN_CONSTAT(r.id, "inutilisé", "info", "Aucun appelant connu dans le patrimoine (point d'entrée applicatif ou code inutilisé)", "")
      AN_MARQUER(statut, r.id, "inutilise")
    finsi
  suivant
  pour chaque r dans requete("select id, genre from noeuds where genre in ('TABLE', 'VUE', 'VUE_MAT') and entrant = 0")
    AN_CONSTAT(r.id, "inutilisé", "info", sisinon(r.genre = "TABLE", "Table ni lue ni écrite par le code analysé", "Vue lue par aucun objet analysé"), "")
    AN_MARQUER(statut, r.id, "orphelin")
  suivant
retourner

procedure AN_CACHEES(statut)
  pour chaque r dans requete("select l.de, l.vers, l.nature, l.origine, n.nom from liens l join noeuds n on n.id = l.vers where l.cachee")
    AN_CONSTAT(r.de, "dépendance cachée", "info", "Dépendance cachée vers " + r.nom + " (" + sisinon(r.origine = nul, "", r.origine) + ")", ;
               LIBELLE_NATURE(r.nature) + " " + r.nom)
    AN_MARQUER(statut, r.de, "cachee")
  suivant
retourner

&&
&& Schéma fonctionnel : processus métier = point d'entrée + routines atteintes + données touchées
&&

fonction AN_PROCESSUS()
  locale entrees = requete("select id, nom, genre, module from noeuds where genre in ('API', 'JOB', 'ETL', 'CONNECTEUR') order by module, genre, nom")
  si #entrees = 0
    entrees = requete("select id, nom, genre, module from noeuds where genre = 'PROCEDURE' and entrant = 0 order by module, nom limit 40")
  finsi
  locale adj = {}
  pour chaque l dans requete("select distinct de, vers, nature from liens")
    locale a = chaine(l.de)
    si adj[a] = nul
      adj[a] = {}
    finsi
    inserer(adj[a], {v = chaine(l.vers), nature = l.nature})
  suivant
  locale genres_ = {}
  pour chaque r dans requete("select id, genre, nom, module from noeuds where niveau >= 3")
    genres_[chaine(r.id)] = r
  suivant
  locale r = {}
  pour chaque e dans entrees
    locale p = {entree = e, routines = {}, lit = {}, ecrit = {}, fichiers = {}, modules = {}}
    locale vus = {}
    locale file_ = {chaine(e.id)}
    vus[chaine(e.id)] = vrai
    locale i = 1
    tantque i <= #file_ et i < 400
      pour chaque s dans sisinon(adj[file_[i]] = nul, {}, adj[file_[i]])
        locale g = genres_[s.v]
        si g <> nul
          p.modules[g.module] = vrai
          si s.nature = "EXEC" ou s.nature = "APPEL" ou s.nature = "DECLENCHEUR"
            si vus[s.v] = nul
              vus[s.v] = vrai
              inserer(file_, s.v)
              inserer(p.routines, g)
            finsi
          sinonsi s.nature = "SELECT"
            p.lit[g.nom] = g
          sinonsi s.nature = "ES"
            p.fichiers[g.nom] = g
          sinonsi s.nature <> "FK"
            p.ecrit[g.nom] = g
          finsi
        finsi
      suivant
      i += 1
    fintantque
    inserer(r, p)
  suivant
retourner r

&&
&& Amont / aval d'un nœud (réseau de dépendances)
&&

fonction AN_VOISINAGE(id, profondeur)
  && {niveaux = id -> rang (négatif : amont, positif : aval), liens = {de, vers, nature, cachee}}
  locale niv = {}
  niv[chaine(id)] = 0
  locale liens_ = {}
  locale vus_l = {}
  && aval
  locale front = {chaine(id)}
  pour d = 1 a profondeur
    locale suivant_ = {}
    pour chaque x dans front
      pour chaque l dans ST_SORTANTS(x)
        locale k = l.de + ">" + l.vers + ">" + l.nature
        si vus_l[k] = nul
          vus_l[k] = vrai
          inserer(liens_, l)
        finsi
        si niv[chaine(l.vers)] = nul
          niv[chaine(l.vers)] = d
          inserer(suivant_, chaine(l.vers))
        finsi
      suivant
    suivant
    front = suivant_
  suivant
  && amont
  front = {chaine(id)}
  pour d = 1 a profondeur
    locale suivant_ = {}
    pour chaque x dans front
      pour chaque l dans ST_ENTRANTS(x)
        locale k = l.de + ">" + l.vers + ">" + l.nature
        si vus_l[k] = nul
          vus_l[k] = vrai
          inserer(liens_, l)
        finsi
        si niv[chaine(l.de)] = nul
          niv[chaine(l.de)] = 0 - d
          inserer(suivant_, chaine(l.de))
        finsi
      suivant
    suivant
    front = suivant_
  suivant
retourner {niveaux = niv, liens = liens_}

&&
&& Tableau de bord des constats (Markdown)
&&

fonction AN_RAPPORT()
  locale l = {"# Analyses du patrimoine", ""}
  locale tot = requete("select genre, count(*) as n from noeuds where niveau >= 3 group by genre order by n desc")
  inserer(l, "## Inventaire")
  pour chaque r dans tot
    inserer(l, "- **" + GENRE_INFO(r.genre).lib + "** : " + r.n)
  suivant
  inserer(l, "- **Liens** : " + valeursql("select count(*) from liens") + " dont " + valeursql("select count(*) from liens where cachee") + " cachés")
  inserer(l, "")
  pour chaque g dans {{"cycle", "Cycles d'appels"}, {"code mort", "Code mort"}, {"inutilisé", "Objets inutilisés"}, ;
                      {"dépendance cachée", "Dépendances cachées"}, {"complexité", "Complexité élevée"}}
    locale rs = requete("select c.noeud, n.nom, n.genre, c.message, c.detail from constats c join noeuds n on n.id = c.noeud where c.genre = ? order by n.nom limit 200", g[1])
    inserer(l, "## " + g[2] + " (" + #rs + ")")
    si #rs = 0
      inserer(l, "Aucun.")
    finsi
    pour chaque r dans rs
      inserer(l, "- [" + r.nom + "](noeud:" + r.noeud + ") — " + r.message + sisinon(r.detail = nul ou r.detail = "", "", " · " + MDCODE(COURT(r.detail, 120))))
    suivant
    inserer(l, "")
  suivant
retourner joindre(l, car(10))
