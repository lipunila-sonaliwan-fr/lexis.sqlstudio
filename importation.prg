&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : importation et génération automatique de la carte.
&&
&& Sources :
&&   projet AtlasSQL (atlas.duckdb)      SQL Server déjà analysé : objets, colonnes, dépendances, jobs
&&   projet VulcainSQL (vulcain.duckdb)  Firebird déjà analysé : idem (dialecte PSQL)
&&   base DuckDB (.duckdb)               tables, vues, macros, séquences, contraintes
&&   dossier de scripts .sql             T-SQL (GO), PSQL (SET TERM) ou DuckDB
&&   Serveur connecté (onglet Serveur)   serveur[.exe] en Nim ou SQL Server : IM_SERVEUR, sans extension
&&   SQL Server en direct                extension DuckDB « mssql » (lecture seule)
&&   Firebird en direct                  paquet natif « firebird » (lecture seule)
&& Chaque importation passe par IM_INTEGRER : rangement en modules / sous-modules, nœuds,
&& colonnes, liens explicites, puis liens tirés du code (IM_LIENS_CODE) et analyses.
&& Les bases analysées ne sont jamais modifiées ; aucun mot de passe n'est enregistré.

&&
&& Rangement : module et sous-module de chaque objet
&&

fonction IM_PREFIXES_TECHNIQUES()
retourner {"USP_", "SP_", "UFN_", "FN_", "VW_", "V_", "TR_", "TRG_", "TBL_", "T_", "P_", "F_", "PS_", "PKG_", "API_", "ETL_", "JOB_", "MV_"}

fonction IM_DOMAINE(nom)
  && « SP_FACTURE_EMETTRE » -> « FACTURE » ; « CLIENT » -> « CLIENT »
  locale n = majuscule(DERNIERE_PARTIE(nom))
  pour chaque p dans IM_PREFIXES_TECHNIQUES()
    si commencepar(n, p) et #n > #p + 2
      n = souschaine(n, #p + 1)
      sortir
    finsi
  suivant
  locale k = position("_", n)
  si k > 2
    n = gauche(n, k - 1)
  finsi
retourner n

fonction IM_TITRE(s)
  && « FACTURE » -> « Facture »
  s = remplacertexte(chaine(s), "_", " ")
  si s = ""
    retourner s
  finsi
retourner majuscule(gauche(s, 1)) + minuscule(souschaine(s, 2))

procedure IM_RANGER(objs, module_defaut)
  && complète module et sous-module : base / schéma, ou domaine tiré des noms
  pour chaque o dans objs
    si o.module = nul ou o.module = ""
      o.module = sisinon(o.base <> nul et o.base <> "", o.base, module_defaut)
    finsi
  suivant
  && par module : plusieurs schémas -> un sous-module par schéma ; sinon par domaine
  locale schemas = {}
  pour chaque o dans objs
    si o.sousmodule = nul ou o.sousmodule = ""
      locale k = o.module
      si schemas[k] = nul
        schemas[k] = {}
      finsi
      schemas[k][majuscule(sisinon(o.sch = nul, "", o.sch))] = vrai
    finsi
  suivant
  locale domaines = {}
  pour chaque o dans objs
    si o.sousmodule = nul ou o.sousmodule = ""
      si nbelements(schemas[o.module]) > 1
        o.sousmodule = sisinon(o.sch = nul ou o.sch = "", "Commun", o.sch)
      sinon
        o.dom = IM_DOMAINE(o.nom)
        locale k = o.module + "|" + o.dom
        domaines[k] = sisinon(domaines[k] = nul, 0, domaines[k]) + 1
      finsi
    finsi
  suivant
  pour chaque o dans objs
    si (o.sousmodule = nul ou o.sousmodule = "") et o.dom <> nul
      si domaines[o.module + "|" + o.dom] >= 2
        o.sousmodule = IM_TITRE(o.dom)
      sinon
        o.sousmodule = "Commun"
      finsi
    finsi
  suivant
retourner

&&
&& Intégration dans le projet
&&

fonction IM_ID_SUIVANT()
  locale m = valeursql("select coalesce(max(id), 0) from noeuds")
retourner m + 1

fonction IM_RACINE()
  locale r = valeursql("select id from noeuds where genre = 'ENTREPRISE' limit 1")
  si r <> nul
    retourner r
  finsi
  locale nom = valeursql("select v from meta where k = 'entreprise'")
  requete("insert into noeuds (id, parent, niveau, genre, nom, titre, couche, ordre) values (?, null, 0, 'ENTREPRISE', ?, ?, 0, 0)", ;
          IM_ID_SUIVANT(), sisinon(nom = nul, "Entreprise", nom), sisinon(nom = nul, "Entreprise", nom))
retourner valeursql("select id from noeuds where genre = 'ENTREPRISE' limit 1")

fonction IM_CONTENEUR(parent, genre_, nom, niveau)
  locale r = valeursql("select id from noeuds where parent = ? and genre = ? and upper(nom) = upper(?) limit 1", parent, genre_, nom)
  si r <> nul
    retourner r
  finsi
  locale id = IM_ID_SUIVANT()
  requete("insert into noeuds (id, parent, niveau, genre, nom, titre, module, couche, ordre) values (?, ?, ?, ?, ?, ?, ?, 0, ?)", ;
          id, parent, niveau, genre_, nom, nom, nom, id)
retourner id

fonction IM_INTEGRER(src, objs, cols, liens_ext)
  && src : {genre, chemin, dialecte, module} ; objs : {genre, nom, sch, base, module, sousmodule,
  && dialecte, definition, nb_lignes, description, paquetage, cle} ; cols : {cle_objet, nom, ordre, type, pk,
  && fk_vers, nullable} ; liens_ext : {de (cle), vers (cle), nature}
  locale sid = valeursql("select coalesce(max(id), 0) + 1 from sources")
  requete("insert into sources values (?, ?, ?, ?, now(), ?, ?)", sid, src.genre, chaine(src.chemin), src.dialecte, #objs, sisinon(src.detail = nul, "", src.detail))
  locale racine = IM_RACINE()
  IM_RANGER(objs, sisinon(src.module = nul, "Principal", src.module))
  locale mods = {}
  locale smods = {}
  locale par_cle = {}
  locale id = IM_ID_SUIVANT()
  locale lot = {}
  && conteneurs
  pour chaque o dans objs
    locale km = majuscule(o.module)
    si mods[km] = nul
      mods[km] = IM_CONTENEUR(racine, "MODULE", o.module, 1)
    finsi
    locale ks = km + "|" + majuscule(o.sousmodule)
    si smods[ks] = nul
      smods[ks] = IM_CONTENEUR(mods[km], "SOUSMODULE", o.sousmodule, 2)
    finsi
  suivant
  id = IM_ID_SUIVANT()
  && objets : les paquetages d'abord (ils contiennent des procédures et fonctions)
  pour passe = 1 a 2
    pour chaque o dans objs
      locale est_paq = o.genre = "PAQUETAGE"
      si (passe = 1 et est_paq) ou (passe = 2 et non est_paq)
        o.id = id
        id += 1
        si o.cle = nul
          o.cle = minuscule(o.module + "." + sisinon(o.sch = nul, "", o.sch) + "." + o.nom)
        finsi
        par_cle[o.cle] = o
        locale parent = smods[majuscule(o.module) + "|" + majuscule(o.sousmodule)]
        locale niveau = 3
        si o.paquetage <> nul et o.paquetage <> ""
          pour chaque p dans objs
            si p.genre = "PAQUETAGE" et majuscule(p.nom) = majuscule(o.paquetage) et p.id <> nul
              parent = p.id
              niveau = 4
            finsi
          suivant
        finsi
        locale def = o.definition
        locale nl = 0
        si def <> nul et def <> ""
          nl = #decouper(def, car(10))
        finsi
        inserer(lot, {ID = o.id, PARENT = parent, NIVEAU = niveau, GENRE = o.genre, NOM = o.nom, SCH = sisinon(o.sch = nul, "", o.sch), ;
                      TITRE = o.nom, MODULE = o.module, SOUSMODULE = o.sousmodule, DIALECTE = sisinon(o.dialecte = nul, src.dialecte, o.dialecte), ;
                      SOURCE = sid, CLE = o.cle, DEFINITION = def, DESCRIPTION = o.description, LIGNES_CODE = nl, ;
                      NB_LIGNES = o.nb_lignes, COUCHE = GENRE_INFO(o.genre).couche, ORDRE = o.id})
      finsi
    suivant
  suivant
  INSERER_LOT("noeuds", {ID = "INTEGER", PARENT = "INTEGER", NIVEAU = "INTEGER", GENRE = "VARCHAR", NOM = "VARCHAR", SCH = "VARCHAR", ;
                         TITRE = "VARCHAR", MODULE = "VARCHAR", SOUSMODULE = "VARCHAR", DIALECTE = "VARCHAR", SOURCE = "INTEGER", ;
                         CLE = "VARCHAR", DEFINITION = "VARCHAR", DESCRIPTION = "VARCHAR", LIGNES_CODE = "INTEGER", NB_LIGNES = "BIGINT", ;
                         COUCHE = "INTEGER", ORDRE = "INTEGER"}, lot)
  && colonnes
  locale lc = {}
  pour chaque c dans sisinon(cols = nul, {}, cols)
    locale o = par_cle[c.cle_objet]
    si o <> nul
      inserer(lc, {NOEUD = o.id, ORDRE = c.ordre, NOM = c.nom, TYPE_ = c.type, PK = c.pk = vrai, FK_VERS = c.fk_vers, NULLABLE = c.nullable <> faux})
    finsi
  suivant
  INSERER_LOT("colonnes", {NOEUD = "INTEGER", ORDRE = "INTEGER", NOM = "VARCHAR", TYPE_ = "VARCHAR", PK = "BOOLEAN", FK_VERS = "VARCHAR", NULLABLE = "BOOLEAN"}, lc)
  && liens explicites (dépendances déjà connues, clés étrangères)
  locale ll = {}
  pour chaque l dans sisinon(liens_ext = nul, {}, liens_ext)
    locale a = par_cle[l.de]
    locale b = par_cle[l.vers]
    si a <> nul et b <> nul et a.id <> b.id
      inserer(ll, {DE = a.id, VERS = b.id, NATURE = l.nature, CACHEE = l.cachee = vrai, ORIGINE = sisinon(l.origine = nul, src.genre, l.origine)})
    finsi
  suivant
  INSERER_LOT("liens", {DE = "INTEGER", VERS = "INTEGER", NATURE = "VARCHAR", CACHEE = "BOOLEAN", ORIGINE = "VARCHAR"}, ll)
  && liens tirés du code (sauf si la source les fournit déjà)
  si src.liens_fournis <> vrai
    IM_LIENS_CODE(sid)
  finsi
  AN_ANALYSER()
  JOURNAL("info", "Importation " + src.genre + " : " + #objs + " objets (" + chaine(src.chemin) + ")")
retourner sid

&&
&& Liens tirés du code : lecture, écriture, appels, déclencheurs, SQL dynamique
&&

fonction IM_INDEX_NOMS()
  && nom (dernière partie, majuscules) -> liste de {id, genre, module}
  locale idx = {}
  pour chaque r dans requete("select id, upper(nom) as n, genre, module from noeuds where niveau >= 3")
    si idx[r.n] = nul
      idx[r.n] = {}
    finsi
    inserer(idx[r.n], {id = r.id, genre = r.genre, module = r.module})
  suivant
retourner idx

fonction IM_CANDIDAT(idx, nom, module_, soi, genres_ok)
  locale l = idx[majuscule(nom)]
  si l = nul
    retourner nul
  finsi
  locale meilleur = nul
  pour chaque c dans l
    si c.id <> soi et (genres_ok = nul ou genres_ok[c.genre] <> nul)
      si meilleur = nul ou (c.module = module_ et meilleur.module <> module_)
        meilleur = c
      finsi
    finsi
  suivant
retourner meilleur

procedure IM_LIENS_CODE(sid)
  locale idx = IM_INDEX_NOMS()
  locale objs = requete("select id, genre, module, dialecte from noeuds where source = ? and definition is not null", sid)
  locale ids = {}
  pour chaque o dans objs
    inserer(ids, o.id)
  suivant
  && par lots de 200 objets (une requête de découpage lexical par lot)
  locale liens_ = {}
  locale vus = {}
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
        IM_SCANNER(o, toks, idx, liens_, vus, faux)
      finsi
    suivant
    k = fin_ + 1
  fintantque
  INSERER_LOT("liens", {DE = "INTEGER", VERS = "INTEGER", NATURE = "VARCHAR", CACHEE = "BOOLEAN", ORIGINE = "VARCHAR", DETAIL = "VARCHAR"}, liens_)
retourner

procedure IM_SCANNER(o, toks, idx, liens_, vus, cachee)
  && parcourt les jetons d'un objet et ajoute ses liens vers les objets connus
  locale ctx = ""
  locale avant = ""
  locale entete = vrai
  locale n = #toks
  locale gen_code = ENSEMBLE({"PROCEDURE", "FONCTION"})
  locale gen_fonc = ENSEMBLE({"FONCTION"})
  locale gen_don = ENSEMBLE({"TABLE", "VUE", "VUE_MAT", "FONCTION", "FICHIER", "SEQUENCE"})
  locale gen_tab = ENSEMBLE({"TABLE", "VUE", "VUE_MAT"})
  locale i = 1
  tantque i <= n
    locale tk = toks[i]
    locale u = tk.u
    si tk.k = "W" et u = "AS" et entete
      entete = faux
    finsi
    si tk.k = "S"
      && SQL dynamique ou noms dans une chaîne : dépendances cachées
      IM_CHAINE(o, tk.o, idx, liens_, vus)
    sinonsi tk.k = "W" et BL_MOT_CLE(u) et u <> "TABLE"
      faire cas
      cas u = "FROM" ou u = "JOIN" ou u = "USING" ou u = "APPLY"
        ctx = "SELECT"
      cas u = "INTO"
        ctx = sisinon(avant = "MERGE", "MERGE", "INSERT")
      cas u = "UPDATE"
        ctx = "UPDATE"
      cas u = "DELETE"
        ctx = "DELETE"
      cas u = "MERGE"
        ctx = "MERGE"
        avant = "MERGE"
      cas u = "EXEC" ou u = "EXECUTE" ou u = "PROCEDURE" ou u = "CALL"
        ctx = "EXEC"
      cas (u = "ON" ou u = "FOR") et entete et o.genre = "DECLENCHEUR"
        ctx = "DECLENCHEUR"
      cas u = "INSERT"
        avant = "INSERT"
      cas u = "TO" ou u = "COPY"
        ctx = sisinon(ctx = "", "ES", ctx)
      cas u = "WHERE" ou u = "SET" ou u = "SELECT" ou u = "VALUES" ou u = "ON" ou u = "AND" ou u = "OR" ou u = "GROUP" ou u = "ORDER" ou u = "BEGIN" ou u = "END" ou u = "THEN"
        ctx = ""
      fincas
    sinonsi tk.k = "W" et (u = "EXPORT" ou u = "IMPORT")
      ctx = "ES"
    sinonsi tk.k = "W" ou tk.k = "I"
      && nom éventuellement qualifié : a.b.c
      locale nom = tk.o
      tantque i + 2 <= n et toks[i + 1].o = "."
        i += 2
        nom = toks[i].o
      fintantque
      locale court_ = DERNIERE_PARTIE(nom)
      locale suivant_paren = i + 1 <= n et toks[i + 1].o = "("
      locale c = nul
      locale nature = ""
      si suivant_paren
        && f(…) : une fonction du projet ; sinon le contexte décide (INSERT INTO t (…), EXEC p (…))
        c = IM_CANDIDAT(idx, court_, o.module, o.id, gen_fonc)
        nature = "APPEL"
      finsi
      faire cas
      cas c <> nul
        && déjà trouvé
      cas ctx = "EXEC"
        c = IM_CANDIDAT(idx, court_, o.module, o.id, gen_code)
        nature = "EXEC"
      cas ctx = "SELECT"
        c = IM_CANDIDAT(idx, court_, o.module, o.id, gen_don)
        nature = "SELECT"
      cas ctx = "INSERT" ou ctx = "UPDATE" ou ctx = "DELETE" ou ctx = "MERGE"
        c = IM_CANDIDAT(idx, court_, o.module, o.id, gen_tab)
        nature = ctx
      cas ctx = "DECLENCHEUR"
        c = IM_CANDIDAT(idx, court_, o.module, o.id, gen_tab)
        nature = "DECLENCHEUR"
      cas ctx = "ES"
        c = IM_CANDIDAT(idx, court_, o.module, o.id, gen_don)
        nature = "ES"
      fincas
      si c <> nul
        IM_LIEN(liens_, vus, o.id, c.id, nature, cachee, sisinon(cachee, "SQL dynamique", "code"))
      finsi
      && une seule cible après INTO / UPDATE / DELETE / EXEC
      si ctx = "INSERT" ou ctx = "UPDATE" ou ctx = "DELETE" ou ctx = "EXEC" ou ctx = "DECLENCHEUR" ou ctx = "MERGE"
        ctx = ""
      finsi
    finsi
    i += 1
  fintantque
retourner

procedure IM_LIEN(liens_, vus, de, vers, nature, cachee, origine)
  locale k = de + ">" + vers + ">" + nature
  si vus[k] <> nul
    retourner
  finsi
  vus[k] = vrai
  inserer(liens_, {DE = de, VERS = vers, NATURE = nature, CACHEE = cachee, ORIGINE = origine})
retourner

procedure IM_CHAINE(o, lit, idx, liens_, vus)
  && chaîne littérale : texte SQL (dynamique) ou nom de fichier
  locale s = chaine(lit)
  si commencepar(s, "N")
    s = souschaine(s, 2)
  finsi
  s = remplacertexte(souschaine(s, 2, max(0, #s - 2)), "''", "'")
  si #s < 3
    retourner
  finsi
  locale up = majuscule(s)
  && fichier externe connu par son nom
  locale f = idx[up]
  si f <> nul
    pour chaque c dans f
      si c.genre = "FICHIER" et c.id <> o.id
        IM_LIEN(liens_, vus, o.id, c.id, "ES", faux, "code")
      finsi
    suivant
  finsi
  si contient(up, "SELECT ") ou contient(up, "FROM ") ou contient(up, "EXEC") ou contient(up, "INSERT ") ou ;
     contient(up, "UPDATE ") ou contient(up, "DELETE ") ou contient(up, "MERGE ")
    locale sous = BL_JETONS(s)
    si #sous > 0
      IM_SCANNER(o, sous, idx, liens_, vus, vrai)
    finsi
  finsi
retourner

&&
&& Projets AtlasSQL et VulcainSQL
&&

fonction IM_GENRE_ATLAS(g)
  locale t = {TABLE = "TABLE", VUE = "VUE", PROCEDURE = "PROCEDURE", FONCTION = "FONCTION", DECLENCHEUR = "DECLENCHEUR", ;
              SEQUENCE = "SEQUENCE", TYPE = "TYPE", DOMAINE = "TYPE", PAQUETAGE = "PAQUETAGE", TABLE_GTT = "TABLE", ;
              FONCTION_EXTERNE = "FONCTION", JOB = "JOB"}
retourner t[majuscule(sisinon(g = nul, "", g))]

fonction IM_PROJET(chemin_, dialecte_)
  && chemin : dossier du projet ou fichier .duckdb ; dialecte : tsql (Atlas) ou psql (Vulcain)
  locale f = chemin_
  si fichier.estdossier(f)
    f = fichier.joindre(chemin_, sisinon(dialecte_ = "psql", "vulcain.duckdb", "atlas.duckdb"))
  finsi
  si non fichier.existe(f)
    erreur "fichier introuvable : " + f
  finsi
  essayer
    requete("detach database if exists imp")
  capturer e
  finessayer
  requete("attach " + SQLTEXTE(f) + " as imp (read_only)")
  locale objs = {}
  locale cols = {}
  locale liens_ = {}
  locale par_id = {}
  essayer
    locale bases = valeursql("select count(distinct serveur || '.' || base) from imp.objets")
    pour chaque r dans requete("select id, serveur, base, sch, nom, genre, definition, lignes, parent_nom from imp.objets " + ;
                               "where genre in ('TABLE','VUE','PROCEDURE','FONCTION','DECLENCHEUR','SEQUENCE','TYPE','DOMAINE'," + ;
                               "'PAQUETAGE','TABLE_GTT','FONCTION_EXTERNE')")
      locale g = IM_GENRE_ATLAS(r.genre)
      si g <> nul
        locale mod_ = sisinon(bases > 1, r.serveur + " · " + r.base, r.base)
        locale o = {genre = g, nom = r.nom, sch = r.sch, base = r.base, module = mod_, dialecte = dialecte_, ;
                    definition = r.definition, nb_lignes = r.lignes, cle = "imp" + r.id}
        inserer(objs, o)
        par_id[chaine(r.id)] = o
      finsi
    suivant
    pour chaque c dans requete("select objet_id, nom, ordre, type_sql, pk, fk_vers, nullable from imp.colonnes")
      si par_id[chaine(c.objet_id)] <> nul
        inserer(cols, {cle_objet = "imp" + c.objet_id, nom = c.nom, ordre = c.ordre, type = c.type_sql, pk = c.pk, fk_vers = c.fk_vers, nullable = c.nullable})
      finsi
    suivant
    pour chaque d dans requete("select de_id, vers_id, nature, origine from imp.dependances where vers_id is not null")
      si par_id[chaine(d.de_id)] <> nul et par_id[chaine(d.vers_id)] <> nul
        locale nat = majuscule(sisinon(d.nature = nul, "", d.nature))
        si nat = "LECTURE" ou nat = "SELECT"
          nat = "SELECT"
        sinonsi nat = "APPEL" ou nat = "FONCTION"
          nat = "APPEL"
        sinonsi nat = "EXEC" ou nat = "EXECUTE"
          nat = "EXEC"
        finsi
        inserer(liens_, {de = "imp" + d.de_id, vers = "imp" + d.vers_id, nature = nat, ;
                         cachee = contient(minuscule(sisinon(d.origine = nul, "", d.origine)), "dynam"), origine = sisinon(dialecte_ = "psql", "VulcainSQL", "AtlasSQL")})
      finsi
    suivant
    && jobs planifiés (étapes T-SQL ou PSQL)
    essayer
      locale jobs = {}
      pour chaque j dans requete("select serveur, job, etape, nom_etape, commande, base, frequence from imp.ext_jobs order by serveur, job, etape")
        locale kj = j.serveur + "|" + j.job
        si jobs[kj] = nul
          jobs[kj] = {genre = "JOB", nom = j.job, sch = "", base = j.base, module = sisinon(bases > 1, j.serveur + " · " + sisinon(j.base = nul, "", j.base), sisinon(j.base = nul, "Jobs", j.base)), ;
                      sousmodule = "Jobs planifiés", dialecte = dialecte_, definition = "-- job " + j.job + sisinon(j.frequence = nul, "", " (" + j.frequence + ")"), ;
                      cle = "job" + kj}
          inserer(objs, jobs[kj])
        finsi
        jobs[kj].definition = jobs[kj].definition + car(10) + "-- étape " + j.etape + " : " + sisinon(j.nom_etape = nul, "", j.nom_etape) + car(10) + ;
                              sisinon(j.commande = nul, "", j.commande)
      suivant
    capturer e2
    finessayer
  capturer e
    requete("detach database if exists imp")
    erreur "projet illisible : " + e
  finessayer
  requete("detach database if exists imp")
  && les liens explicites viennent de l'analyse d'AtlasSQL / VulcainSQL ; on complète par le code
  locale sid = IM_INTEGRER({genre = sisinon(dialecte_ = "psql", "VulcainSQL", "AtlasSQL"), chemin = f, dialecte = dialecte_, ;
                            module = fichier.nom(chemin_)}, objs, cols, liens_)
retourner #objs

&&
&& Base DuckDB
&&

fonction IM_LISTE(v)
  && liste DuckDB : table, ou texte « [a, b] » selon la version du runtime
  si v = nul
    retourner {}
  finsi
  si type(v) = "table"
    retourner v
  finsi
  locale t = rogner(chaine(v))
  si commencepar(t, "[") et finitpar(t, "]")
    t = souschaine(t, 2, #t - 2)
  finsi
  locale r = {}
  pour chaque x dans decouper(t, ",")
    si rogner(x) <> ""
      inserer(r, rogner(x))
    finsi
  suivant
retourner r

fonction IM_DUCKDB(chemin_)
  si non fichier.existe(chemin_)
    erreur "fichier introuvable : " + chemin_
  finsi
  essayer
    requete("detach database if exists imp")
  capturer e
  finessayer
  requete("attach " + SQLTEXTE(chemin_) + " as imp (read_only)")
  locale objs = {}
  locale cols = {}
  locale liens_ = {}
  locale module_ = remplacertexte(fichier.nom(chemin_), ".duckdb", "")
  essayer
    pour chaque r dans requete("select schema_name, table_name, estimated_size, sql from duckdb_tables() where database_name = 'imp'")
      inserer(objs, {genre = "TABLE", nom = r.table_name, sch = r.schema_name, module = module_, dialecte = "pgsql", definition = nul, ;
                     nb_lignes = r.estimated_size, cle = minuscule(r.schema_name + "." + r.table_name), ddl = r.sql})
    suivant
    pour chaque r dans requete("select schema_name, view_name, sql from duckdb_views() where database_name = 'imp' and not internal")
      inserer(objs, {genre = "VUE", nom = r.view_name, sch = r.schema_name, module = module_, dialecte = "pgsql", definition = r.sql, ;
                     cle = minuscule(r.schema_name + "." + r.view_name)})
    suivant
    essayer
      pour chaque r dans requete("select schema_name, function_name, function_type, parameters, macro_definition from duckdb_functions() " + ;
                                 "where database_name = 'imp' and not internal and function_type in ('macro', 'table_macro')")
        locale ps = joindre(IM_LISTE(r.parameters), ", ")
        inserer(objs, {genre = "FONCTION", nom = r.function_name, sch = r.schema_name, module = module_, dialecte = "pgsql", ;
                       definition = "CREATE MACRO " + r.function_name + "(" + ps + ") AS " + sisinon(r.function_type = "table_macro", "TABLE ", "") + r.macro_definition, ;
                       cle = minuscule(r.schema_name + "." + r.function_name)})
      suivant
    capturer e3
    finessayer
    essayer
      pour chaque r dans requete("select schema_name, sequence_name from duckdb_sequences() where database_name = 'imp'")
        inserer(objs, {genre = "SEQUENCE", nom = r.sequence_name, sch = r.schema_name, module = module_, dialecte = "pgsql", cle = minuscule(r.schema_name + "." + r.sequence_name)})
      suivant
    capturer e4
    finessayer
    && colonnes et clés
    locale pks = {}
    essayer
      pour chaque r dans requete("select schema_name, table_name, constraint_type, constraint_column_names, referenced_table " + ;
                                 "from duckdb_constraints() where database_name = 'imp' and constraint_type in ('PRIMARY KEY', 'FOREIGN KEY')")
        locale cle_t = minuscule(r.schema_name + "." + r.table_name)
        si r.constraint_type = "PRIMARY KEY"
          pour chaque c dans IM_LISTE(r.constraint_column_names)
            pks[cle_t + "." + minuscule(c)] = vrai
          suivant
        sinonsi r.referenced_table <> nul
          inserer(liens_, {de = cle_t, vers = minuscule(r.schema_name + "." + r.referenced_table), nature = "FK"})
        finsi
      suivant
    capturer e5
    finessayer
    pour chaque r dans requete("select schema_name, table_name, column_name, column_index, data_type, is_nullable from duckdb_columns() " + ;
                               "where database_name = 'imp' order by schema_name, table_name, column_index")
      locale cle_t = minuscule(r.schema_name + "." + r.table_name)
      inserer(cols, {cle_objet = cle_t, nom = r.column_name, ordre = r.column_index, type = r.data_type, ;
                     pk = pks[cle_t + "." + minuscule(r.column_name)] = vrai, nullable = r.is_nullable})
    suivant
  capturer e
    requete("detach database if exists imp")
    erreur "base illisible : " + e
  finessayer
  requete("detach database if exists imp")
  && la clé d'intégration doit porter le module (IM_INTEGRER la recalcule sinon)
  pour chaque o dans objs
    o.cle = minuscule(module_ + "." + o.cle)
  suivant
  pour chaque c dans cols
    c.cle_objet = minuscule(module_ + "." + c.cle_objet)
  suivant
  pour chaque l dans liens_
    l.de = minuscule(module_ + "." + l.de)
    l.vers = minuscule(module_ + "." + l.vers)
  suivant
  IM_INTEGRER({genre = "DuckDB", chemin = chemin_, dialecte = "pgsql", module = module_}, objs, cols, liens_)
retourner #objs

&&
&& Dossier de scripts .sql
&&

fonction IM_PREPARER_SCRIPT(texte_)
  && Firebird : SET TERM ^ ; … ^ -> instructions ordinaires
  si non contient(majuscule(texte_), "SET TERM")
    retourner texte_
  finsi
  locale res = {}
  locale term = ""
  pour chaque l dans decouper(texte_, car(10))
    locale u = majuscule(rogner(l))
    si commencepar(u, "SET TERM")
      locale p = decouper(rogner(souschaine(rogner(l), 9)), " ")
      term = rogner(p[1])
    sinon
      locale lr = rognerd(l)
      si term <> "" et term <> ";" et finitpar(lr, term)
        lr = gauche(lr, #lr - #term)
      finsi
      inserer(res, lr)
    finsi
  suivant
retourner joindre(res, car(10))

fonction IM_DECOUPER_SCRIPT(texte_, dialecte_)
  && un script -> liste de {genre, nom, sch, definition, colonnes, fks}
  texte_ = IM_PREPARER_SCRIPT(texte_)
  locale lignes_ = decouper(texte_, car(10))
  locale toks = BL_JETONS(texte_)
  locale debuts = {}
  locale prof = 0
  locale prec = nul
  pour i = 1 a #toks
    locale tk = toks[i]
    si tk.o = "("
      prof += 1
    sinonsi tk.o = ")"
      prof -= 1
    sinonsi tk.k = "W" et prof = 0 et (tk.u = "CREATE" ou tk.u = "RECREATE" ou (tk.u = "ALTER" et i + 1 <= #toks et (toks[i + 1].u = "PROCEDURE" ou toks[i + 1].u = "FUNCTION" ou toks[i + 1].u = "VIEW" ou toks[i + 1].u = "TRIGGER")))
      si prec = nul ou prec.o = ";" ou prec.u = "GO" ou prec.u = "END" ou prec.l < tk.l
        inserer(debuts, i)
      finsi
    finsi
    si tk.k <> "C"
      prec = tk
    finsi
  suivant
  locale r = {}
  pour k = 1 a #debuts
    locale d = debuts[k]
    locale f = sisinon(k < #debuts, debuts[k + 1] - 1, #toks)
    && genre et nom
    locale j = d + 1
    tantque j <= f et (toks[j].u = "OR" ou toks[j].u = "ALTER" ou toks[j].u = "REPLACE" ou toks[j].u = "UNIQUE" ou toks[j].u = "GLOBAL" ou ;
                       toks[j].u = "TEMPORARY" ou toks[j].u = "TEMP" ou toks[j].u = "CLUSTERED" ou toks[j].u = "NONCLUSTERED")
      j += 1
    fintantque
    si j <= f
      locale gm = toks[j].u
      si gm = "MATERIALIZED"
        j += 1
        gm = "MATVIEW"
      finsi
      locale tg = {TABLE = "TABLE", VIEW = "VUE", MATVIEW = "VUE_MAT", PROCEDURE = "PROCEDURE", PROC = "PROCEDURE", FUNCTION = "FONCTION", ;
                   MACRO = "FONCTION", TRIGGER = "DECLENCHEUR", SEQUENCE = "SEQUENCE", GENERATOR = "SEQUENCE", DOMAIN = "TYPE", ;
                   TYPE = "TYPE", PACKAGE = "PAQUETAGE"}
      locale g = tg[gm]
      si g <> nul
        j += 1
        tantque j <= f et (toks[j].u = "IF" ou toks[j].u = "NOT" ou toks[j].u = "EXISTS" ou toks[j].u = "BODY")
          j += 1
        fintantque
        locale dn = j
        tantque j + 2 <= f et toks[j + 1].o = "."
          j += 2
        fintantque
        locale sch = ""
        si j > dn
          sch = DERNIERE_PARTIE(toks[j - 2].o)
        finsi
        locale nom = DERNIERE_PARTIE(toks[j].o)
        && texte : les lignes de l'objet (sans GO final)
        locale l1 = toks[d].l
        locale l2 = sisinon(k < #debuts, toks[debuts[k + 1]].l - 1, #lignes_)
        si l2 < l1
          l2 = l1
        finsi
        locale morceau = {}
        pour x = l1 a min(l2, #lignes_)
          inserer(morceau, lignes_[x])
        suivant
        tantque #morceau > 0 et (majuscule(rogner(morceau[#morceau])) = "GO" ou rogner(morceau[#morceau]) = "")
          retirer(morceau)
        fintantque
        locale o = {genre = g, nom = nom, sch = sch, dialecte = dialecte_, definition = joindre(morceau, car(10))}
        si g = "TABLE"
          o.colonnes = IM_COLONNES_DDL(toks, j + 1, f)
          o.ddl = o.definition
          o.definition = nul
        finsi
        si g = "SEQUENCE" ou g = "TYPE"
          o.ddl = o.definition
          o.definition = nul
        finsi
        inserer(r, o)
      finsi
    finsi
  suivant
retourner r

fonction IM_COLONNES_DDL(toks, d, f)
  && CREATE TABLE t ( a INT PRIMARY KEY, b INT REFERENCES x(id), CONSTRAINT … FOREIGN KEY (c) REFERENCES y (id) )
  locale cols = {}
  locale fks = {}
  si d > f ou toks[d].o <> "("
    retourner {colonnes = cols, fks = fks}
  finsi
  locale prof = 0
  locale debut_ = d + 1
  locale fin_table = f
  pour i = d a f
    si toks[i].o = "("
      prof += 1
    sinonsi toks[i].o = ")"
      prof -= 1
      si prof = 0
        fin_table = i
        sortir
      finsi
    finsi
  suivant
  locale morceaux = {}
  prof = 0
  pour i = d + 1 a fin_table
    locale o = toks[i].o
    si o = "("
      prof += 1
    sinonsi o = ")"
      prof -= 1
    finsi
    si (o = "," et prof = 0) ou i = fin_table
      inserer(morceaux, {d = debut_, f = i - 1})
      debut_ = i + 1
    finsi
  suivant
  locale ordre = 0
  locale pk_cols = {}
  pour chaque m dans morceaux
    si m.f >= m.d
      locale u1 = toks[m.d].u
      si u1 = "CONSTRAINT" ou u1 = "PRIMARY" ou u1 = "FOREIGN" ou u1 = "UNIQUE" ou u1 = "CHECK" ou u1 = "INDEX" ou u1 = "KEY"
        locale pf = BL_CHERCHER0(toks, m.d, m.f, "REFERENCES")
        si pf > 0 et pf + 1 <= m.f
          inserer(fks, IM_NOM_APRES(toks, pf + 1, m.f))
        finsi
        si BL_CHERCHER0(toks, m.d, m.f, "PRIMARY") > 0
          pour i = m.d a m.f
            si toks[i].k = "W" ou toks[i].k = "I"
              si non BL_MOT_CLE(toks[i].u)
                pk_cols[majuscule(DERNIERE_PARTIE(toks[i].o))] = vrai
              finsi
            finsi
          suivant
        finsi
      sinon
        ordre += 1
        locale pr = BL_CHERCHER0(toks, m.d, m.f, "REFERENCES")
        locale fin_type = m.f
        pour i = m.d + 1 a m.f
          si toks[i].k = "W" et (toks[i].u = "NOT" ou toks[i].u = "NULL" ou toks[i].u = "PRIMARY" ou toks[i].u = "DEFAULT" ou ;
                                  toks[i].u = "REFERENCES" ou toks[i].u = "IDENTITY" ou toks[i].u = "CONSTRAINT" ou toks[i].u = "UNIQUE" ou toks[i].u = "CHECK")
            fin_type = i - 1
            sortir
          finsi
        suivant
        locale col = {nom = DERNIERE_PARTIE(toks[m.d].o), ordre = ordre, type = BL_TXT(toks, m.d + 1, fin_type), ;
                      pk = BL_CHERCHER0(toks, m.d, m.f, "PRIMARY") > 0, nullable = BL_CHERCHER0(toks, m.d, m.f, "NOT") = 0, fk_vers = nul}
        si pr > 0 et pr + 1 <= m.f
          col.fk_vers = IM_NOM_APRES(toks, pr + 1, m.f)
          inserer(fks, col.fk_vers)
        finsi
        inserer(cols, col)
      finsi
    finsi
  suivant
  pour chaque c dans cols
    si pk_cols[majuscule(c.nom)] <> nul
      c.pk = vrai
    finsi
  suivant
retourner {colonnes = cols, fks = fks}

fonction IM_NOM_APRES(toks, i, f)
  && nom éventuellement qualifié qui commence en i : schéma.table -> table
  locale n = toks[i].o
  tantque i + 2 <= f et toks[i + 1].o = "."
    i += 2
    n = toks[i].o
  fintantque
retourner DERNIERE_PARTIE(n)

fonction IM_SCRIPTS(dossier_, dialecte_)
  locale objs = {}
  locale cols = {}
  locale liens_ = {}
  locale module_ = fichier.nom(dossier_)
  locale fichiers = {}
  si fichier.estfichier(dossier_)
    inserer(fichiers, dossier_)
    module_ = remplacertexte(fichier.nom(dossier_), ".sql", "")
  sinon
    pour chaque n dans fichier.liste(dossier_, vrai)
      si finitpar(minuscule(n), ".sql")
        inserer(fichiers, fichier.joindre(dossier_, n))
      finsi
    suivant
  finsi
  pour chaque ch dans fichiers
    locale txt = ""
    essayer
      txt = fichier.lire(ch)
    capturer e
      txt = ""
    finessayer
    pour chaque o dans IM_DECOUPER_SCRIPT(txt, dialecte_)
      o.module = module_
      o.cle = minuscule(module_ + "." + o.sch + "." + o.nom)
      si o.colonnes <> nul
        pour chaque c dans o.colonnes.colonnes
          inserer(cols, {cle_objet = o.cle, nom = c.nom, ordre = c.ordre, type = c.type, pk = c.pk, nullable = c.nullable, fk_vers = c.fk_vers})
        suivant
        pour chaque fk dans o.colonnes.fks
          inserer(liens_, {de = o.cle, vers_nom = fk, nature = "FK"})
        suivant
        o.colonnes = nul
      finsi
      inserer(objs, o)
    suivant
  suivant
  && clés étrangères : la table visée est cherchée par son nom dans le lot
  locale par_nom = {}
  pour chaque o dans objs
    par_nom[majuscule(o.nom)] = o.cle
  suivant
  locale liens_ok = {}
  pour chaque l dans liens_
    si par_nom[majuscule(l.vers_nom)] <> nul
      inserer(liens_ok, {de = l.de, vers = par_nom[majuscule(l.vers_nom)], nature = "FK"})
    finsi
  suivant
  IM_INTEGRER({genre = "Scripts", chemin = dossier_, dialecte = dialecte_, module = module_}, objs, cols, liens_ok)
retourner #objs

&&
&& SQL Server en direct (extension DuckDB « mssql »)
&&

procedure IM_EXTENSION(nom, depot)
  essayer
    requete("load " + nom)
  capturer e
    essayer
      requete("install " + nom + sisinon(depot = nul, "", " from " + depot))
      requete("load " + nom)
    capturer e2
      erreur "extension DuckDB « " + nom + " » indisponible (accès Internet ou proxy ?) : " + COURT(chaine(e2), 160)
    finessayer
  finessayer
retourner

fonction IM_VALEUR_CNX(v)
  si v = nul
    retourner ""
  finsi
  si ";" $ v ou rogner(v) <> v ou commencepar(v, "{")
    retourner "{" + remplacertexte(v, "}", "}}") + "}"
  finsi
retourner v

fonction IM_MSSQL(cnx)
  && cnx : {serveur, base, auth (sql | windows), utilisateur, motdepasse, confiance}
  IM_EXTENSION("mssql", "community")
  locale c = "Server=" + cnx.serveur + ";Database=" + cnx.base
  si cnx.auth = "windows"
    c = c + ";Integrated Security=SSPI"
  sinon
    c = c + ";User Id=" + cnx.utilisateur + ";Password=" + IM_VALEUR_CNX(cnx.motdepasse)
  finsi
  c = c + ";Encrypt=yes" + sisinon(cnx.confiance, ";TrustServerCertificate=yes", "") + ";Application Name=AtlasSQL Studio"
  essayer
    requete("detach database if exists ms")
  capturer e
  finessayer
  requete("attach " + SQLTEXTE(c) + " as ms (type mssql, read_only)")
  locale scan = "mssql_scan('ms', "
  locale objs = {}
  locale cols = {}
  locale liens_ = {}
  locale module_ = cnx.base
  essayer
    locale q = "SELECT s.name AS sch, o.name AS nom, RTRIM(o.type) AS t, m.definition AS def, " + ;
      "CAST((SELECT SUM(p.rows) FROM sys.partitions p WHERE p.object_id = o.object_id AND p.index_id IN (0, 1)) AS BIGINT) AS nb " + ;
      "FROM sys.objects o JOIN sys.schemas s ON s.schema_id = o.schema_id LEFT JOIN sys.sql_modules m ON m.object_id = o.object_id " + ;
      "WHERE o.is_ms_shipped = 0 AND o.type IN ('U','V','P','FN','IF','TF','TR','SO')"
    pour chaque r dans requete("select * from " + scan + SQLTEXTE(q) + ")")
      locale tg = {U = "TABLE", V = "VUE", P = "PROCEDURE", FN = "FONCTION", TF = "FONCTION", TR = "DECLENCHEUR", SO = "SEQUENCE"}
      tg["IF"] = "FONCTION"
      locale g = tg[r.t]
      inserer(objs, {genre = g, nom = r.nom, sch = r.sch, module = module_, dialecte = "tsql", definition = r.def, nb_lignes = r.nb, ;
                     cle = minuscule(module_ + "." + r.sch + "." + r.nom)})
    suivant
    locale qc = "SELECT s.name AS sch, t.name AS tab, c.name AS nom, c.column_id AS ordre, ty.name + CASE WHEN ty.name IN ('varchar','nvarchar','char','nchar') " + ;
      "THEN '(' + CASE WHEN c.max_length = -1 THEN 'max' ELSE CAST(c.max_length AS VARCHAR(10)) END + ')' ELSE '' END AS typ, c.is_nullable AS nl, " + ;
      "CAST(CASE WHEN EXISTS (SELECT 1 FROM sys.index_columns ic JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id " + ;
      "WHERE i.is_primary_key = 1 AND ic.object_id = c.object_id AND ic.column_id = c.column_id) THEN 1 ELSE 0 END AS BIT) AS pk " + ;
      "FROM sys.columns c JOIN sys.tables t ON t.object_id = c.object_id JOIN sys.schemas s ON s.schema_id = t.schema_id " + ;
      "JOIN sys.types ty ON ty.user_type_id = c.user_type_id WHERE t.is_ms_shipped = 0"
    pour chaque r dans requete("select * from " + scan + SQLTEXTE(qc) + ")")
      inserer(cols, {cle_objet = minuscule(module_ + "." + r.sch + "." + r.tab), nom = r.nom, ordre = r.ordre, type = r.typ, pk = r.pk = vrai ou r.pk = 1, nullable = r.nl})
    suivant
    locale qf = "SELECT ps.name AS s1, pt.name AS t1, rs.name AS s2, rt.name AS t2 FROM sys.foreign_keys fk " + ;
      "JOIN sys.tables pt ON pt.object_id = fk.parent_object_id JOIN sys.schemas ps ON ps.schema_id = pt.schema_id " + ;
      "JOIN sys.tables rt ON rt.object_id = fk.referenced_object_id JOIN sys.schemas rs ON rs.schema_id = rt.schema_id"
    pour chaque r dans requete("select * from " + scan + SQLTEXTE(qf) + ")")
      inserer(liens_, {de = minuscule(module_ + "." + r.s1 + "." + r.t1), vers = minuscule(module_ + "." + r.s2 + "." + r.t2), nature = "FK"})
    suivant
    && jobs de l'agent (msdb) : facultatif
    essayer
      locale qj = "SELECT j.name AS job, s.step_id AS etape, s.step_name AS nom_etape, s.command AS cmd FROM msdb.dbo.sysjobs j " + ;
        "JOIN msdb.dbo.sysjobsteps s ON s.job_id = j.job_id WHERE s.subsystem = 'TSQL' AND s.database_name = " + SQLTEXTE(cnx.base) + " ORDER BY j.name, s.step_id"
      locale jobs = {}
      pour chaque r dans requete("select * from " + scan + SQLTEXTE(qj) + ")")
        si jobs[r.job] = nul
          jobs[r.job] = {genre = "JOB", nom = r.job, sch = "", module = module_, sousmodule = "Jobs planifiés", dialecte = "tsql", ;
                         definition = "-- job " + r.job, cle = minuscule(module_ + ".job." + r.job)}
          inserer(objs, jobs[r.job])
        finsi
        jobs[r.job].definition = jobs[r.job].definition + car(10) + "-- étape " + r.etape + " : " + r.nom_etape + car(10) + r.cmd
      suivant
    capturer ej
    finessayer
  capturer e
    requete("detach database if exists ms")
    erreur "SQL Server : " + e
  finessayer
  requete("detach database if exists ms")
  IM_INTEGRER({genre = "SQL Server", chemin = cnx.serveur + "/" + cnx.base, dialecte = "tsql", module = module_}, objs, cols, liens_)
retourner #objs

&&
&& Base du serveur connecté (onglet Serveur) : lecture directe, sans extension
&&

fonction IM_SERVEUR(base_)
  locale objs = {}
  locale cols = {}
  locale liens_ = {}
  locale tg = {U = "TABLE", V = "VUE", P = "PROCEDURE", FN = "FONCTION", TF = "FONCTION", TR = "DECLENCHEUR", SO = "SEQUENCE"}
  tg["IF"] = "FONCTION"
  pour chaque r dans SV_L("select s.name, o.name, rtrim(o.type), m.definition, " + ;
      "cast((select sum(p.rows) from sys.partitions p where p.object_id = o.object_id and p.index_id in (0, 1)) as bigint) " + ;
      "from sys.objects o join sys.schemas s on s.schema_id = o.schema_id left join sys.sql_modules m on m.object_id = o.object_id " + ;
      "where o.is_ms_shipped = 0 and o.type in ('U','V','P','FN','IF','TF','TR','SO')", base_)
    inserer(objs, {genre = tg[r[3]], nom = r[2], sch = r[1], module = base_, dialecte = "tsql", definition = sisinon(r[4] = NUL0, nul, r[4]), ;
                   nb_lignes = sisinon(r[5] = NUL0, nul, entier(valeur(r[5]))), cle = minuscule(base_ + "." + r[1] + "." + r[2])})
  suivant
  pour chaque r dans SV_L("select s.name, t.name, c.name, c.column_id, ty.name, c.max_length, c.precision, c.scale, c.is_nullable, " + ;
      "case when exists (select 1 from sys.index_columns ic join sys.indexes i on i.object_id = ic.object_id and i.index_id = ic.index_id " + ;
      "where i.is_primary_key = 1 and ic.object_id = c.object_id and ic.column_id = c.column_id) then 1 else 0 end, " + ;
      "(select top 1 rt.name from sys.foreign_key_columns fc join sys.tables rt on rt.object_id = fc.referenced_object_id where fc.parent_object_id = c.object_id and fc.parent_column_id = c.column_id) " + ;
      "from sys.columns c join sys.objects t on t.object_id = c.object_id join sys.schemas s on s.schema_id = t.schema_id " + ;
      "join sys.types ty on ty.user_type_id = c.user_type_id where t.is_ms_shipped = 0 and t.type in ('U','V')", base_)
    inserer(cols, {cle_objet = minuscule(base_ + "." + r[1] + "." + r[2]), nom = r[3], ordre = entier(valeur(r[4])), type = EX_TYPE(r[5], r[6], r[7], r[8]), ;
                   pk = r[10] = "1", nullable = r[9] = "1", fk_vers = sisinon(r[11] = NUL0, nul, r[11])})
  suivant
  pour chaque r dans SV_L("select ps.name, pt.name, rs.name, rt.name from sys.foreign_keys fk " + ;
      "join sys.tables pt on pt.object_id = fk.parent_object_id join sys.schemas ps on ps.schema_id = pt.schema_id " + ;
      "join sys.tables rt on rt.object_id = fk.referenced_object_id join sys.schemas rs on rs.schema_id = rt.schema_id", base_)
    inserer(liens_, {de = minuscule(base_ + "." + r[1] + "." + r[2]), vers = minuscule(base_ + "." + r[3] + "." + r[4]), nature = "FK"})
  suivant
  && travaux de l'Agent : facultatif
  essayer
    locale jobs = {}
    pour chaque r dans SV_L("select j.name, s.step_id, s.step_name, s.command from msdb.dbo.sysjobs j join msdb.dbo.sysjobsteps s on s.job_id = j.job_id " + ;
        "where s.subsystem = 'TSQL' and s.database_name = " + LT(base_) + " order by j.name, s.step_id", nul)
      si jobs[r[1]] = nul
        jobs[r[1]] = {genre = "JOB", nom = r[1], sch = "", module = base_, sousmodule = "Jobs planifiés", dialecte = "tsql", ;
                      definition = "-- job " + r[1], cle = minuscule(base_ + ".job." + r[1])}
        inserer(objs, jobs[r[1]])
      finsi
      jobs[r[1]].definition = jobs[r[1]].definition + car(10) + "-- étape " + r[2] + " : " + r[3] + car(10) + r[4]
    suivant
  capturer ej
  finessayer
  si #objs = 0
    erreur "la base « " + base_ + " » ne contient aucun objet"
  finsi
  IM_RETIRER_SOURCE("Serveur SQL", SV.cnx.hote + "," + SV.cnx.port + "/" + base_)
  locale sid = IM_INTEGRER({genre = "Serveur SQL", chemin = SV.cnx.hote + "," + SV.cnx.port + "/" + base_, dialecte = "tsql", module = base_}, objs, cols, liens_)
  && les documentations écrites avant cette importation reviennent sur leurs objets
  requete("update noeuds set doc = a.doc from ancienne_doc a where noeuds.cle = a.cle and noeuds.source = ?", sid)
retourner #objs

procedure IM_RETIRER_SOURCE(genre_, chemin_)
  && une nouvelle importation de la même base remplace la précédente ; les documentations sont mises de côté
  requete("create or replace temp table ancienne_doc (cle varchar, doc varchar)")
  pour chaque s dans requete("select id from sources where genre = ? and chemin = ?", genre_, chemin_)
    requete("insert into ancienne_doc select cle, doc from noeuds where source = ? and doc is not null and doc <> ''", s.id)
    requete("delete from liens where de in (select id from noeuds where source = ?) or vers in (select id from noeuds where source = ?)", s.id, s.id)
    requete("delete from colonnes where noeud in (select id from noeuds where source = ?)", s.id)
    requete("delete from constats where noeud in (select id from noeuds where source = ?)", s.id)
    requete("delete from noeuds where source = ?", s.id)
    requete("delete from sources where id = ?", s.id)
  suivant
retourner

&&
&& Firebird en direct (paquet natif « firebird »)
&&

fonction IM_TYPE_FB(ft, lg, pr, ec)
  locale t = {}
  t["7"] = "SMALLINT"
  t["8"] = "INTEGER"
  t["16"] = "BIGINT"
  t["10"] = "FLOAT"
  t["27"] = "DOUBLE PRECISION"
  t["12"] = "DATE"
  t["13"] = "TIME"
  t["35"] = "TIMESTAMP"
  t["14"] = "CHAR"
  t["37"] = "VARCHAR"
  t["261"] = "BLOB"
  t["23"] = "BOOLEAN"
  locale n = t[chaine(ft)]
  si n = nul
    retourner "TYPE_" + chaine(ft)
  finsi
  si (n = "CHAR" ou n = "VARCHAR") et lg <> nul
    retourner n + "(" + chaine(lg) + ")"
  finsi
  si (n = "INTEGER" ou n = "BIGINT" ou n = "SMALLINT") et ec <> nul et ec < 0
    retourner "NUMERIC(" + chaine(sisinon(pr = nul ou pr = 0, 18, pr)) + "," + chaine(0 - ec) + ")"
  finsi
retourner n

fonction IM_FIREBIRD(cnx)
  && cnx : {base (hôte:chemin ou alias), utilisateur, motdepasse}
  locale fb = paquet("firebird")
  locale db = fb.connecter(cnx.base, cnx.utilisateur, cnx.motdepasse, {lecture = vrai})
  locale objs = {}
  locale cols = {}
  locale liens_ = {}
  locale module_ = remplacertexte(remplacertexte(fichier.nom(remplacertexte(cnx.base, ":", "/")), ".fdb", ""), ".FDB", "")
  essayer
    pour chaque r dans db:requete("SELECT TRIM(RDB$RELATION_NAME) AS NOM, RDB$VIEW_SOURCE AS SRC FROM RDB$RELATIONS WHERE COALESCE(RDB$SYSTEM_FLAG, 0) = 0")
      si r.src = nul
        inserer(objs, {genre = "TABLE", nom = r.nom, sch = "", module = module_, dialecte = "psql", cle = minuscule(module_ + ".." + r.nom)})
      sinon
        inserer(objs, {genre = "VUE", nom = r.nom, sch = "", module = module_, dialecte = "psql", ;
                       definition = "CREATE OR ALTER VIEW " + r.nom + " AS" + car(10) + r.src, cle = minuscule(module_ + ".." + r.nom)})
      finsi
    suivant
    && paramètres des procédures
    locale params = {}
    pour chaque p dans db:requete("SELECT TRIM(pp.RDB$PROCEDURE_NAME) AS P, TRIM(pp.RDB$PARAMETER_NAME) AS N, pp.RDB$PARAMETER_TYPE AS S, " + ;
                                  "f.RDB$FIELD_TYPE AS FT, f.RDB$CHARACTER_LENGTH AS LG, f.RDB$FIELD_PRECISION AS PR, f.RDB$FIELD_SCALE AS EC " + ;
                                  "FROM RDB$PROCEDURE_PARAMETERS pp JOIN RDB$FIELDS f ON f.RDB$FIELD_NAME = pp.RDB$FIELD_SOURCE " + ;
                                  "ORDER BY pp.RDB$PROCEDURE_NAME, pp.RDB$PARAMETER_TYPE, pp.RDB$PARAMETER_NUMBER")
      si params[p.p] = nul
        params[p.p] = {entrees = {}, sorties = {}}
      finsi
      inserer(sisinon(p.s = 0, params[p.p].entrees, params[p.p].sorties), p.n + " " + IM_TYPE_FB(p.ft, p.lg, p.pr, p.ec))
    suivant
    pour chaque r dans db:requete("SELECT TRIM(RDB$PROCEDURE_NAME) AS NOM, RDB$PROCEDURE_SOURCE AS SRC FROM RDB$PROCEDURES " + ;
                                  "WHERE COALESCE(RDB$SYSTEM_FLAG, 0) = 0 AND RDB$PROCEDURE_SOURCE IS NOT NULL")
      locale ps = sisinon(params[r.nom] = nul, {entrees = {}, sorties = {}}, params[r.nom])
      locale d = "CREATE OR ALTER PROCEDURE " + r.nom
      si #ps.entrees > 0
        d = d + " (" + joindre(ps.entrees, ", ") + ")"
      finsi
      si #ps.sorties > 0
        d = d + car(10) + "RETURNS (" + joindre(ps.sorties, ", ") + ")"
      finsi
      inserer(objs, {genre = "PROCEDURE", nom = r.nom, sch = "", module = module_, dialecte = "psql", ;
                     definition = d + car(10) + "AS" + car(10) + r.src, cle = minuscule(module_ + ".." + r.nom)})
    suivant
    essayer
      pour chaque r dans db:requete("SELECT TRIM(RDB$FUNCTION_NAME) AS NOM, RDB$FUNCTION_SOURCE AS SRC FROM RDB$FUNCTIONS " + ;
                                    "WHERE COALESCE(RDB$SYSTEM_FLAG, 0) = 0 AND RDB$FUNCTION_SOURCE IS NOT NULL")
        inserer(objs, {genre = "FONCTION", nom = r.nom, sch = "", module = module_, dialecte = "psql", ;
                       definition = "CREATE OR ALTER FUNCTION " + r.nom + car(10) + "AS" + car(10) + r.src, cle = minuscule(module_ + ".." + r.nom)})
      suivant
    capturer e2
    finessayer
    pour chaque r dans db:requete("SELECT TRIM(RDB$TRIGGER_NAME) AS NOM, TRIM(RDB$RELATION_NAME) AS REL, RDB$TRIGGER_SOURCE AS SRC FROM RDB$TRIGGERS " + ;
                                  "WHERE COALESCE(RDB$SYSTEM_FLAG, 0) = 0 AND RDB$TRIGGER_SOURCE IS NOT NULL")
      inserer(objs, {genre = "DECLENCHEUR", nom = r.nom, sch = "", module = module_, dialecte = "psql", ;
                     definition = "CREATE OR ALTER TRIGGER " + r.nom + sisinon(r.rel = nul, "", " FOR " + r.rel) + car(10) + r.src, cle = minuscule(module_ + ".." + r.nom)})
    suivant
    pour chaque r dans db:requete("SELECT TRIM(rf.RDB$RELATION_NAME) AS T, TRIM(rf.RDB$FIELD_NAME) AS N, rf.RDB$FIELD_POSITION AS O, rf.RDB$NULL_FLAG AS NN, " + ;
                                  "f.RDB$FIELD_TYPE AS FT, f.RDB$CHARACTER_LENGTH AS LG, f.RDB$FIELD_PRECISION AS PR, f.RDB$FIELD_SCALE AS EC " + ;
                                  "FROM RDB$RELATION_FIELDS rf JOIN RDB$FIELDS f ON f.RDB$FIELD_NAME = rf.RDB$FIELD_SOURCE " + ;
                                  "JOIN RDB$RELATIONS r ON r.RDB$RELATION_NAME = rf.RDB$RELATION_NAME WHERE COALESCE(r.RDB$SYSTEM_FLAG, 0) = 0")
      inserer(cols, {cle_objet = minuscule(module_ + ".." + r.t), nom = r.n, ordre = sisinon(r.o = nul, 0, r.o) + 1, type = IM_TYPE_FB(r.ft, r.lg, r.pr, r.ec), ;
                     pk = faux, nullable = r.nn = nul})
    suivant
    essayer
      pour chaque r dans db:requete("SELECT TRIM(rc.RDB$RELATION_NAME) AS T1, TRIM(r2.RDB$RELATION_NAME) AS T2 FROM RDB$RELATION_CONSTRAINTS rc " + ;
                                    "JOIN RDB$REF_CONSTRAINTS ref ON ref.RDB$CONSTRAINT_NAME = rc.RDB$CONSTRAINT_NAME " + ;
                                    "JOIN RDB$RELATION_CONSTRAINTS r2 ON r2.RDB$CONSTRAINT_NAME = ref.RDB$CONST_NAME_UQ WHERE rc.RDB$CONSTRAINT_TYPE = 'FOREIGN KEY'")
        inserer(liens_, {de = minuscule(module_ + ".." + r.t1), vers = minuscule(module_ + ".." + r.t2), nature = "FK"})
      suivant
    capturer e3
    finessayer
  capturer e
    essayer
      db:fermer()
    capturer e4
    finessayer
    erreur "Firebird : " + e
  finessayer
  essayer
    db:fermer()
  capturer e5
  finessayer
  IM_INTEGRER({genre = "Firebird", chemin = cnx.base, dialecte = "psql", module = module_}, objs, cols, liens_)
retourner #objs

&&
&& Remise à zéro du projet
&&

procedure IM_VIDER()
  pour chaque t dans {"noeuds", "liens", "colonnes", "constats", "sources", "ia_cache"}
    requete("delete from " + t)
  suivant
retourner
