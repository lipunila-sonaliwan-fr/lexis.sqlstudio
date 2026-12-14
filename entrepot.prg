&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : entrepôt DuckDB du projet (studio.duckdb), réglages, petits outils.
&&
&& Le modèle est fractal : tout est nœud (table « noeuds »), rangé par parent.
&&   niveau 0  ENTREPRISE   (une seule racine)
&&   niveau 1  MODULE       (domaine fonctionnel, base de données…)
&&   niveau 2  SOUSMODULE   (schéma, sous-domaine, préfixe…)
&&   niveau 3+ objets SQL   (tables, vues, procédures… ; un PAQUETAGE contient des objets)
&&   niveau 4  flux         (blocs du code, colonnes : calculés à la volée, voir blocs.prg)
&&   niveau 5  instructions (texte SQL de chaque bloc)
&& Les liens (table « liens ») relient deux objets : lecture, écriture, appel, déclencheur,
&& clé étrangère, dépendance cachée (SQL dynamique, déclencheur implicite…).

fonction SCHEMA_STUDIO()
retourner {;
  "create table if not exists meta (k varchar primary key, v varchar)", ;
  "create table if not exists sources (id integer, genre varchar, chemin varchar, dialecte varchar, quand timestamp, objets integer, detail varchar)", ;
  "create table if not exists noeuds (id integer primary key, parent integer, niveau integer, genre varchar, nom varchar, sch varchar, " + ;
    "titre varchar, module varchar, sousmodule varchar, dialecte varchar, source integer, cle varchar, definition varchar, description varchar, " + ;
    "doc varchar, lignes_code integer, complexite integer, nb_lignes bigint, entrant integer, sortant integer, statut varchar, " + ;
    "couche integer, ordre integer, couleur varchar)", ;
  "create table if not exists liens (de integer, vers integer, nature varchar, cachee boolean, origine varchar, detail varchar)", ;
  "create table if not exists colonnes (noeud integer, ordre integer, nom varchar, type_ varchar, pk boolean, fk_vers varchar, nullable boolean)", ;
  "create table if not exists constats (noeud integer, genre varchar, niveau varchar, message varchar, detail varchar)", ;
  "create table if not exists ia_cache (cle varchar primary key, texte varchar, quand timestamp)", ;
  "create table if not exists journal (quand timestamp, niveau varchar, message varchar)"}

procedure OUVRIR_STUDIO(dossier_)
  fichier.creerdossier(dossier_)
  locale chemin_ = fichier.joindre(dossier_, "studio.duckdb")
  essayer
    ouvrirbase(chemin_)
  capturer e
    paquet("interface").alerte("Impossible d'ouvrir le projet " + chemin_ + car(10) + car(10) + e + car(10) + car(10) + ;
                               "SQL Studio est peut-être déjà ouvert sur ce projet.", "stop", "AtlasSQL Studio")
    erreur "projet indisponible"
  finessayer
  pour chaque s dans SCHEMA_STUDIO()
    requete(s)
  suivant
  si valeursql("select count(*) from meta where k = 'version'") = 0
    requete("insert into meta values ('version', '1')")
  finsi
retourner

&&
&& Requêtes paramétrées (0 à 12 paramètres) : RQ liste des lignes, RV première valeur
&&

fonction RQ(sql, p)
  locale n = sisinon(p = nul, 0, #p)
  si p <> nul et p.n <> nul
    n = p.n
  finsi
  faire cas
  cas n = 0
    retourner requete(sql)
  cas n = 1
    retourner requete(sql, p[1])
  cas n = 2
    retourner requete(sql, p[1], p[2])
  cas n = 3
    retourner requete(sql, p[1], p[2], p[3])
  cas n = 4
    retourner requete(sql, p[1], p[2], p[3], p[4])
  cas n = 5
    retourner requete(sql, p[1], p[2], p[3], p[4], p[5])
  cas n = 6
    retourner requete(sql, p[1], p[2], p[3], p[4], p[5], p[6])
  cas n = 7
    retourner requete(sql, p[1], p[2], p[3], p[4], p[5], p[6], p[7])
  cas n = 8
    retourner requete(sql, p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8])
  cas n = 9
    retourner requete(sql, p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9])
  cas n = 10
    retourner requete(sql, p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10])
  cas n = 11
    retourner requete(sql, p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10], p[11])
  fincas
retourner requete(sql, p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[10], p[11], p[12])

fonction RV(sql, p)
  locale r = RQ(sql, p)
  si #r = 0
    retourner nul
  finsi
  pour chaque k, v dans r[1]
    retourner v
  suivant
retourner nul

fonction SQLTEXTE(s)
retourner "'" + remplacertexte(chaine(s), "'", "''") + "'"

procedure INSERER_LOT(table_, spec, liste)
  && insertion en masse : la liste de fiches passe en JSON (unnest(from_json))
  && json() met les clefs en majuscules : la spécification les utilise donc telles quelles
  si liste = nul ou #liste = 0
    retourner
  finsi
  locale sq = "insert into " + table_ + " by name select unnest(from_json(?, " + SQLTEXTE("[" + json(spec) + "]") + "), recursive := true)"
  locale lot = {}
  pour chaque l dans liste
    inserer(lot, l)
    si #lot >= 300
      requete(sq, json(lot))
      lot = {}
    finsi
  suivant
  si #lot > 0
    requete(sq, json(lot))
  finsi
retourner

procedure JOURNAL(niveau, message)
  essayer
    requete("insert into journal values (now(), ?, ?)", niveau, message)
  capturer e
  finessayer
retourner

&&
&& Réglages du poste (~/.sqlstudio.json) : jamais de mot de passe ni de clé
&&

fonction FICHIER_REGLAGES()
retourner fichier.joindre(fichier.dossierperso(), ".sqlstudio.json")

fonction REGLAGES_DEFAUT()
retourner {sombre = vrai, projet = "", animation = vrai, liens = vrai, minicarte = vrai, ;
           ia_moteur = "regles", ia_modele = "", ia_url = "", ia_nom = "", ia_cle_env = "", ;
           dialecte_cible = "tsql", profondeur_reseau = 2, recents = {}}

fonction LIRE_REGLAGES()
  locale r = REGLAGES_DEFAUT()
  locale p = FICHIER_REGLAGES()
  si fichier.existe(p)
    essayer
      pour chaque k, v dans dejson(fichier.lire(p))
        r[majuscule(k)] = v
      suivant
    capturer e
    finessayer
  finsi
retourner r

procedure ECRIRE_REGLAGES
  essayer
    fichier.ecrire(FICHIER_REGLAGES(), json(REG))
  capturer e
  finessayer
retourner

&&
&& Petits outils de texte
&&

fonction COURT(s, n)
  si s = nul
    retourner ""
  finsi
  s = chaine(s)
  si #s <= n
    retourner s
  finsi
retourner gauche(s, max(1, n - 1)) + "…"

fonction NB(v)
  si v = nul
    retourner "-"
  finsi
  si v >= 1000000
    retourner chaine(arrondi(v / 1000000, 1)) + " M"
  finsi
  si v >= 10000
    retourner chaine(arrondi(v / 1000, 1)) + " k"
  finsi
retourner chaine(arrondi(v, 2))

fonction XML(s)
  && texte pour un attribut ou un nœud SVG
  si s = nul
    retourner ""
  finsi
  s = chaine(s)
  s = remplacertexte(s, "&", "&amp;")
  s = remplacertexte(s, "<", "&lt;")
  s = remplacertexte(s, ">", "&gt;")
  s = remplacertexte(s, car(34), "&quot;")
  s = remplacertexte(s, "'", "&apos;")
retourner s

fonction F1(x)
  && nombre court pour le SVG (une décimale)
retourner chaine(arrondi(x * 10) / 10)

fonction BORNE(x, a, b)
  si x < a
    retourner a
  finsi
  si x > b
    retourner b
  finsi
retourner x

fonction MDCODE(s)
retourner "`" + remplacertexte(chaine(s), "`", "'") + "`"

fonction CELLULES_MD(l)
  locale p = decouper(l, "|")
  locale c = {}
  pour i = 2 a #p - 1
    inserer(c, rogner(p[i]))
  suivant
retourner c

fonction SEPARATEUR_MD(l)
  locale s = remplacertexte(remplacertexte(remplacertexte(remplacertexte(l, "|", ""), "-", ""), ":", ""), " ", "")
retourner s = "" et "-" $ l

fonction MD(texte_)
  && le contrôle markdown ne rend pas les tableaux : ils deviennent des listes lisibles
  si texte_ = nul
    retourner ""
  finsi
  locale ls = decouper(chaine(texte_), car(10))
  locale res = {}
  locale ent = nul
  locale dans_code = faux
  pour i = 1 a #ls
    locale l = rogner(ls[i])
    si commencepar(l, "```")
      dans_code = non dans_code
      inserer(res, ls[i])
    sinonsi dans_code
      inserer(res, ls[i])
    sinonsi souschaine(l, 1, 1) = "|" et droite(l, 1) = "|" et #l > 1
      si SEPARATEUR_MD(l)
        && filet d'en-tête
      sinonsi i < #ls et SEPARATEUR_MD(rogner(ls[i + 1]))
        ent = CELLULES_MD(l)
      sinon
        locale c = CELLULES_MD(l)
        si #c = 2
          inserer(res, "- **" + c[1] + "** : " + c[2])
        sinonsi #c > 0
          locale parts = {"**" + c[1] + "**"}
          pour j = 2 a #c
            si c[j] <> "" et c[j] <> "-"
              si ent <> nul et j <= #ent
                inserer(parts, ent[j] + " : " + c[j])
              sinon
                inserer(parts, c[j])
              finsi
            finsi
          suivant
          inserer(res, "- " + joindre(parts, " · "))
        finsi
      finsi
    sinon
      ent = sisinon(l = "", ent, nul)
      inserer(res, ls[i])
    finsi
  suivant
retourner joindre(res, car(10))

fonction ENSEMBLE(liste)
  locale t = {}
  pour chaque v dans liste
    t[majuscule(v)] = vrai
  suivant
retourner t

fonction DERNIERE_PARTIE(nom)
  && « srv.base.dbo.CLIENT » -> « CLIENT » ; crochets et guillemets retirés
  locale n = remplacertexte(remplacertexte(remplacertexte(chaine(nom), "[", ""), "]", ""), car(34), "")
  locale p = decouper(n, ".")
retourner p[#p]
