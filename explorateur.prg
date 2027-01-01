&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : explorateur du serveur, actions sur chaque objet, outils (F2), définition (F12),
&& importation d'une base dans la carte et publication d'un objet vers le serveur.
&&
&& Comme dans la console, une action ne modifie jamais les données d'elle-même : elle ouvre un script à relire
&& avant F5. Seules les lectures partent tout de suite, avec les ordres donnés à un travail de l'Agent.

procedure EX_CREER(parent_)
  EX = {noeuds = {}, sel = nul, menu = nul}
  locale g = parent_:ajouter(ui.conteneur("bordure"))
  locale b = g:ajouter(ui.rangee())
  b.ancrage = "haut"
  b.marge = 2
  b.espacement = 2
  OUTIL(b, "Actions ▾", @EX_ACTIONS_EV, "Actions sur l'objet choisi (clic droit, ou barre d'espace)")
  OUTIL(b, "Outils ▾", @EX_OUTILS_EV, "Surveiller, entretenir, modèles de scripts (F2)")
  OUTIL(b, "↻", @EX_ACTUALISER_EV, "Relire le nœud choisi")
  EX.arbre = g:ajouter(ui.arbre())
  EX.arbre.ancrage = "centre"
  EX.arbre.surdeploiement = @EX_DEPLIER_EV
  EX.arbre.surselection = @EX_CHOIX_EV
  EX.arbre.surdoubleclic = @EX_DOUBLE_EV
  EX.arbre.surclicdroit = @EX_ACTIONS_EV
  EX.arbre.surtouchebas = @EX_TOUCHE_EV
retourner

&&
&& Arbre : chaque nœud est lu à son premier déploiement
&&

fonction EX_FEUILLES()
retourner "|col|ix|fk|par|trig|seq|luc|xsd|syn|tdb|tsrv|util|compte|audit|lie|travail|"

fonction EX_CLE(chemin)
retourner joindre(chemin, ui.sep)

procedure EX_NOEUD(pere, genre_, lib, nom, sch, base_, extra)
  locale ch = {}
  si pere <> nul
    ch = copier(pere.chemin)
  finsi
  inserer(ch, lib + sisinon(extra = nul ou extra = "", "", "   " + extra))
  locale n = {genre = genre_, lib = lib, nom = nom, sch = sch, base = base_, extra = sisinon(extra = nul, "", extra), chemin = ch, lu = faux, pere = pere}
  EX.arbre:ajouter(ch)
  EX.noeuds[EX_CLE(ch)] = n
  si non ("|" + genre_ + "|" $ EX_FEUILLES())
    && un enfant provisoire : il donne au nœud sa flèche
    locale p = copier(ch)
    inserer(p, "…")
    EX.arbre:ajouter(p)
  sinon
    n.lu = vrai
  finsi
  locale ic = EX_ICONE(genre_)
  essayer
    EX.arbre:icone(ch, ic[1], ic[2])
  capturer e
    DBG("icône : " + e)
  finessayer
  si pere <> nul
    si pere.fils = nul
      pere.fils = {}
    finsi
    inserer(pere.fils, n)
  finsi
retourner n

fonction EX_ICONE(g)
  faire cas
  cas g = "serveur"
    retourner {"sql", "#38BDF8"}
  cas g = "base"
    retourner {"sql", "#FBBF24"}
  cas g = "table"
    retourner {"texte", "#3B82F6"}
  cas g = "vue" ou g = "syn"
    retourner {"texte", "#14B8A6"}
  cas g = "proc" ou g = "fonc" ou g = "trig" ou g = "tdb" ou g = "tsrv"
    retourner {"code", "#A78BFA"}
  cas g = "luc" ou g = "ix"
    retourner {"rechercher", "#A855F7"}
  cas commencepar(g, "d")
    retourner {"dossier", "#94A3B8"}
  fincas
retourner {"fichier", "#94A3B8"}

procedure EX_RACINE()
  EX.arbre:vider()
  EX.noeuds = {}
  EX.sel = nul
  locale r = EX_NOEUD(nul, "serveur", SV.cnx.hote + "," + SV.cnx.port, "", "", "", "")
  EX.racine = r
  EX_LIRE(r)
  EX.arbre:deplier(r.chemin)
  pour chaque f dans r.fils
    si f.genre = "base" et minuscule(f.nom) = minuscule(SV.cnx.base) et minuscule(f.nom) <> "master"
      EX_LIRE(f)
      EX.arbre:deplier(f.chemin)
    finsi
  suivant
retourner

procedure EX_VIDER_NOEUD(n)
  pour chaque f dans sisinon(n.fils = nul, {}, n.fils)
    EX_VIDER_NOEUD(f)
    EX.noeuds[EX_CLE(f.chemin)] = nul
    EX.arbre:supprimer(f.chemin)
  suivant
  n.fils = {}
retourner

procedure EX_LIRE(n)
  && lit les enfants d'un nœud
  locale provisoire = copier(n.chemin)
  inserer(provisoire, "…")
  locale b = n.base
  locale oid = "object_id(" + LT(CR(n.sch) + "." + CR(n.nom)) + ")"
  EX_VIDER_NOEUD(n)
  faire cas
  cas n.genre = "serveur"
    pour chaque r dans SV_L("select name from sys.databases order by case when name in ('master','tempdb','model','msdb') then 1 else 0 end, name", nul)
      EX_NOEUD(n, "base", r[1], r[1], "", r[1], "")
    suivant
    EX_DOSSIERS(n, {{"dcompte", "Comptes"}, {"daudit", "Audits"}, {"dlie", "Serveurs liés"}, {"dtsrv", "Déclencheurs du serveur"}, {"dagent", "Travaux de l'Agent"}})
  cas n.genre = "base"
    EX_DOSSIERS(n, {{"dtable", "Tables"}, {"dvue", "Vues"}, {"dproc", "Procédures stockées"}, {"dfonc", "Fonctions"}, {"dseq", "Séquences"}, {"dsyn", "Synonymes"}, {"dxsd", "Schémas XML"}})
    si SV.nim
      EX_DOSSIERS(n, {{"dluc", "Index Lucene"}})
    finsi
    EX_DOSSIERS(n, {{"dtdb", "Déclencheurs de la base"}, {"dutil", "Utilisateurs et rôles"}})
  cas n.genre = "table"
    EX_DOSSIERS(n, {{"dcol", "Colonnes"}, {"dix", "Index"}, {"dcle", "Clés étrangères"}, {"dtrig", "Déclencheurs"}})
  cas n.genre = "vue"
    EX_DOSSIERS(n, {{"dcol", "Colonnes"}})
  cas n.genre = "proc" ou n.genre = "fonc"
    EX_DOSSIERS(n, {{"dpar", "Paramètres"}})
  autrement
    locale q = EX_REQUETES(oid)[n.genre]
    si q <> nul
      pour chaque r dans SV_L(q[2], b)
        si q[3]
          EX_NOEUD(n, q[1], r[1] + "." + r[2], r[2], r[1], b, "")
        sinon
          EX_NOEUD(n, q[1], r[1], r[1], n.sch, b, sisinon(#r > 1 et r[2] <> NUL0, r[2], ""))
        finsi
      suivant
    finsi
  fincas
  n.lu = vrai
  essayer
    EX.arbre:supprimer(provisoire)
  capturer e
  finessayer
  si #n.fils = 0
    locale v = copier(n.chemin)
    inserer(v, "(vide)")
    EX.arbre:ajouter(v)
    EX.noeuds[EX_CLE(v)] = nul
  sinon
    essayer
      locale v2 = copier(n.chemin)
      inserer(v2, "(vide)")
      EX.arbre:supprimer(v2)
    capturer e
    finessayer
  finsi
retourner

procedure EX_DOSSIERS(n, liste)
  pour chaque x dans liste
    EX_NOEUD(n, x[1], x[2], n.nom, n.sch, n.base, "")
  suivant
retourner

fonction EX_REQUETES(oid)
  && dossier -> {genre des enfants, requête, vrai : « schéma, nom » ; faux : « nom, précision »}
  locale q = {}
  q["dtable"] = {"table", "select schema_name(schema_id), name from sys.tables order by 1, 2", vrai}
  q["dvue"] = {"vue", "select schema_name(schema_id), name from sys.views order by 1, 2", vrai}
  q["dproc"] = {"proc", "select schema_name(schema_id), name from sys.procedures order by 1, 2", vrai}
  q["dfonc"] = {"fonc", "select schema_name(schema_id), name from sys.objects where type in ('FN','IF','TF') order by 1, 2", vrai}
  q["dseq"] = {"seq", "select schema_name(schema_id), name from sys.sequences order by 1, 2", vrai}
  q["dsyn"] = {"syn", "select name, 'vers ' + base_object_name from sys.synonyms order by 1", faux}
  q["dxsd"] = {"xsd", "select schema_name(schema_id), name from sys.xml_schema_collections where name <> 'sys' order by 1, 2", vrai}
  q["dluc"] = {"luc", "select name, 'sur ' + object_name + isnull(', ' + cast(documents as varchar(20)) + ' lignes, ' + cast(size_on_disk / 1024 as varchar(20)) + ' Ko', '') from sys.lucene_indexes order by 1", faux}
  q["dtdb"] = {"tdb", "select name, case when is_disabled = 1 then 'désactivé' else '' end from sys.triggers t where parent_class = 0 and not exists (select * from sys.server_triggers s where s.name = t.name) order by 1", faux}
  q["dutil"] = {"util", "select name, lower(replace(type_desc, '_', ' ')) from sys.database_principals order by case when type = 'R' then 1 else 0 end, name", faux}
  q["dcompte"] = {"compte", "select name, case when type = 'R' then 'rôle' when is_disabled = 1 then 'désactivé' when loginproperty(name, 'IsLocked') = 1 then 'BLOQUÉ' else '' end from sys.server_principals where name not like '##%' order by case when type = 'R' then 1 else 0 end, name", faux}
  q["daudit"] = {"audit", "select name, case when is_state_enabled = 1 then 'actif' else 'arrêté' end from sys.server_audits order by 1", faux}
  q["dlie"] = {"lie", "select name, isnull(data_source, '') from sys.servers where is_linked = 1 order by 1", faux}
  q["dagent"] = {"travail", "select j.name, case when j.enabled = 0 then 'suspendu' when a.start_execution_date is not null and a.stop_execution_date is null then 'EN COURS' else case v.last_run_outcome when 0 then 'échec' when 1 then 'réussi' when 3 then 'arrêté' else 'jamais lancé' end + isnull(', prochain ' + convert(varchar(16), msdb.dbo.agent_datetime(n.d, n.t), 120), '') end from msdb.dbo.sysjobs j left join msdb.dbo.sysjobservers v on v.job_id = j.job_id left join msdb.dbo.sysjobactivity a on a.job_id = j.job_id and a.session_id = (select max(session_id) from msdb.dbo.syssessions) outer apply (select top 1 x.next_run_date d, x.next_run_time t from msdb.dbo.sysjobschedules x where x.job_id = j.job_id and x.next_run_date > 0 order by 1, 2) n order by 1", faux}
  q["dtsrv"] = {"tsrv", "select name, case when is_disabled = 1 then 'désactivé' else '' end from sys.server_triggers order by 1", faux}
  q["dcol"] = {"col", "select c.name, t.name + case when t.name like '%char' or t.name like '%binary' then '(' + case when c.max_length = -1 then 'max' else cast(case when t.name like 'n%' then c.max_length/2 else c.max_length end as varchar(9)) end + ')' when t.name in ('decimal','numeric') then '(' + cast(c.precision as varchar(9)) + ',' + cast(c.scale as varchar(9)) + ')' else '' end + case when c.is_nullable = 1 then ', null' else ', non null' end + case when c.is_identity = 1 then ', identité' else '' end from sys.columns c join sys.types t on t.user_type_id = c.user_type_id where c.object_id = " + oid + " order by c.column_id", faux}
  q["dix"] = {"ix", "select i.name, lower(i.type_desc) + case when i.is_primary_key = 1 then ', clé primaire' when i.is_unique = 1 then ', unique' else '' end from sys.indexes i where i.name is not null and i.object_id = " + oid + " order by i.index_id", faux}
  q["dcle"] = {"fk", "select name, 'vers ' + object_name(referenced_object_id) from sys.foreign_keys where parent_object_id = " + oid + " order by 1", faux}
  q["dtrig"] = {"trig", "select name from sys.triggers where parent_id = " + oid + " order by 1", faux}
  q["dpar"] = {"par", "select p.name, t.name + case when p.is_output = 1 then ', sortie' else '' end from sys.parameters p join sys.types t on t.user_type_id = p.user_type_id where p.name <> '' and p.object_id = " + oid + " order by p.parameter_id", faux}
retourner q

fonction EX_DE(ev)
  si ev = nul ou ev.texte = nul
    retourner nul
  finsi
retourner EX.noeuds[ev.texte]

procedure EX_DEPLIER_EV(ev)
  locale n = EX_DE(ev)
  si n = nul ou n.lu
    retourner
  finsi
  essayer
    EX_LIRE(n)
    EX.arbre:deplier(n.chemin)
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

procedure EX_CHOIX_EV(ev)
  && une sélection dans l'arbre, ou un choix dans le menu contextuel
  si EX.menu <> nul et EX.menu[ev.texte] <> nul et (ev.chemin = nul ou #ev.chemin < 2)
    locale a = EX.menu[ev.texte]
    EX.menu = nul
    EX_APPLIQUER(a)
    retourner
  finsi
  locale n = EX_DE(ev)
  si n <> nul
    EX.sel = n
  finsi
retourner

procedure EX_APPLIQUER(a)
  essayer
    si a.outil <> nul
      EX_OUTIL(a.outil)
    sinon
      EX_FAIRE(a.noeud, a.acte)
    finsi
  capturer e
    SV_DIRE(SV_MSG(e))
    ui.alerte(SV_MSG(e), "stop", "Serveur")
  finessayer
retourner

procedure EX_DOUBLE_EV(ev)
  locale n = EX_DE(ev)
  si n = nul
    n = EX.sel
  finsi
  si n = nul
    retourner
  finsi
  essayer
    faire cas
    cas n.genre = "proc" ou n.genre = "fonc" ou n.genre = "trig"
      EX_SOURCE(n.base, n.sch, n.nom)
    cas n.genre = "tdb" ou n.genre = "tsrv"
      EX_FAIRE(n, "deft")
    cas n.genre = "table" ou n.genre = "vue"
      EX_FAIRE(n, "top")
    fincas
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

procedure EX_TOUCHE_EV(ev)
  si ev.touche = 32
    EX_ACTIONS_EV(ev)
  sinonsi ev.touche = 1073741886 et EX.sel <> nul
    EX_ACTUALISER_EV(ev)
  sinonsi ev.touche = 13
    EX_DOUBLE_EV(nul)
  finsi
retourner

procedure EX_ACTUALISER_EV(ev)
  locale n = EX.sel
  si n = nul
    n = EX.racine
  finsi
  si n = nul ou non SV_PRET()
    retourner
  finsi
  si "|" + n.genre + "|" $ EX_FEUILLES() et n.pere <> nul
    n = n.pere
  finsi
  essayer
    EX_LIRE(n)
    EX.arbre:deplier(n.chemin)
    SV.metabase = ""
    si n.genre = "serveur"
      SV_BASES()
      SV_MONTRER_BASE(SV_DOC())
    finsi
    si SV_DOC() <> nul
      SV_META(SV_DOC().base)
    finsi
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

&&
&& Actions
&&

fonction EX_ACTIONS(n)
  && liste de {libellé, acte}
  locale g = n.genre
  locale r = {}
  faire cas
  cas g = "table" ou g = "vue"
    r = {{"Lire les 1000 premières lignes", "top"}, {"Compter les lignes", "count"}, {"Modèle INSERT", "ins"}, {"Modèle UPDATE", "upd"}}
  cas g = "proc"
    r = {{"Modifier (ALTER)", "alter"}, {"Exécuter", "exec"}, {"Déboguer", "dbg"}}
  cas g = "fonc" ou g = "trig"
    r = {{"Modifier (ALTER)", "alter"}}
  cas g = "base"
    r = {{"Nouveau script dans cette base", "new"}, {"Importer dans la carte", "carte"}, {"Sauvegarder", "sauve"}, {"Sauvegarde différentielle", "sauvediff"}, {"Sauvegarder le journal", "sauvelog"}, ;
         {"Restaurer sous un autre nom", "restaure"}, {"Revenir à un instant", "instant"}, {"Contrôler (DBCC CHECKDB)", "controle"}}
    si SV.nim
      inserer(r, {"Recompacter le fichier de données", "compacte"})
    finsi
    inserer(r, {"Interroger un fichier du serveur", "fichier"})
  cas g = "serveur"
    r = {{"Nouveau script", "new"}}
    si SV.nim
      inserer(r, {"Copier les sources du serveur…", "sources"})
      inserer(r, {"Licence du serveur", "licence"})
    finsi
  cas g = "luc"
    r = {{"Chercher…", "cherche"}, {"Exemples de recherche", "exemples"}, {"Script DROP", "dropluc"}}
  cas g = "dluc"
    r = {{"Créer un index Lucene", "newluc"}}
  cas g = "xsd"
    r = {{"Voir le schéma", "voirxsd"}, {"Contrôler un document", "essaixsd"}, {"Script DROP", "dropxsd"}}
  cas g = "dxsd"
    r = {{"Créer une collection de schémas", "newxsd"}}
  cas g = "syn"
    r = {{"Lire les 1000 premières lignes", "topsyn"}, {"Script DROP", "dropsyn"}}
  cas g = "tdb" ou g = "tsrv"
    r = {{"Voir la définition", "deft"}, {"Désactiver ou activer", "actif"}, {"Script DROP", "dropt"}}
  cas g = "dtdb"
    r = {{"Créer un déclencheur DDL", "newddl"}}
  cas g = "dtsrv"
    r = {{"Créer un déclencheur de connexion", "newlogon"}}
  cas g = "compte"
    si n.extra <> "rôle"
      r = {{"Débloquer", "debloque"}, {"Changer le mot de passe", "mdp"}, {"Désactiver", "desact"}}
    finsi
  cas g = "dcompte"
    r = {{"Créer un compte", "newcompte"}}
    si SV.nim
      inserer(r, {"Échecs et blocages en cours", "blocages"})
    finsi
  cas g = "audit"
    r = {{"Lire le journal", "lireaudit"}, {sisinon(n.extra = "actif", "Arrêter", "Démarrer"), "etataudit"}, {"Script DROP", "dropaudit"}}
  cas g = "travail"
    r = {{"Lancer maintenant", "lance"}, {"Arrêter", "stoppe"}, {"Historique", "histo"}, {"Étapes et planifications", "etapes"}, ;
         {sisinon(n.extra = "suspendu", "Reprendre", "Suspendre"), "suspend"}, {"Script DROP", "droptrav"}}
  cas g = "dagent"
    r = {{"Créer un travail planifié", "newtrav"}}
  cas g = "daudit"
    r = {{"Créer un audit", "newaudit"}}
  cas g = "lie"
    r = {{"Interroger", "liequery"}, {"Transaction répartie", "lietran"}, {"Script DROP", "droplie"}}
  cas g = "dlie"
    r = {{"Lier un serveur", "newlie"}}
    si SV.nim
      inserer(r, {"Transactions réparties en cours", "reparties"})
    finsi
  fincas
  si g = "vue"
    inserer(r, {"Modifier (ALTER)", "alter"})
  finsi
  si g = "table"
    inserer(r, {"Script CREATE TABLE", "create"})
    si SV.nim
      inserer(r, {"Occupation sur disque", "disk"})
    finsi
    inserer(r, {"Importer un CSV", "imp:csv"})
    inserer(r, {"Importer un Parquet", "imp:parquet"})
    inserer(r, {"Importer un fichier natif de bcp", "imp:natif"})
    inserer(r, {"Importer avec un fichier de format", "imp:fmt"})
    inserer(r, {"Compteur IDENTITY", "ident"})
  finsi
  si (g = "table" ou g = "vue") et SV.nim
    inserer(r, {"Créer un index Lucene", "luc"})
  finsi
  si g = "table"
    inserer(r, {"Créer un index plein texte", "ft"})
  finsi
  si "|" + g + "|" $ "|table|vue|proc|fonc|trig|"
    inserer(r, {"Script DROP", "drop"})
  finsi
  inserer(r, {"Actualiser", "ref"})
retourner r

procedure EX_ACTIONS_EV(ev)
  si non SV_PRET()
    retourner
  finsi
  locale n = EX.sel
  si n = nul
    SV_DIRE("Choisissez d'abord un objet dans l'explorateur.")
    retourner
  finsi
  locale m = {}
  locale l = {}
  pour chaque a dans EX_ACTIONS(n)
    inserer(l, a[1])
    m[a[1]] = {noeud = n, acte = a[2]}
  suivant
  EX.menu = m
  EX.arbre:menucontextuel(l)
retourner

procedure EX_SCRIPT(nom, t, base_)
  SV_NOUVEAU(nom, t, base_)
retourner

procedure EX_LANCER(nom, t, base_)
  SV_NOUVEAU(nom, t, base_)
  SV_EXECUTER(faux)
retourner

procedure EX_FAIRE(n, acte)
  locale full = CR(n.sch) + "." + CR(n.nom)
  locale b = n.base
  locale nl = car(10)
  faire cas
  cas acte = "top"
    EX_LANCER(n.nom + ".sql", "select top (1000) *" + nl + "from " + full + ";", b)
  cas acte = "count"
    EX_LANCER(n.nom + ".sql", "select count_big(*) as Lignes" + nl + "from " + full + ";", b)
  cas acte = "disk"
    EX_LANCER(n.nom + ".sql", "exec sp_atlas_stockage " + LT(n.nom) + ";", b)
  cas acte = "ins" ou acte = "upd"
    locale c = {}
    locale v = {}
    pour chaque r dans SV_L("select name from sys.columns where is_computed = 0 and object_id = object_id(" + LT(full) + ") order by column_id", b)
      inserer(c, CR(r[1]))
      inserer(v, sisinon(acte = "ins", "null", CR(r[1]) + " = " + CR(r[1])))
    suivant
    si acte = "ins"
      EX_SCRIPT(n.nom + ".sql", "insert into " + full + nl + "    (" + joindre(c, ", ") + ")" + nl + "values" + nl + "    (" + joindre(v, ", ") + ");", b)
    sinon
      EX_SCRIPT(n.nom + ".sql", "update " + full + nl + "set " + joindre(v, "," + nl + "    ") + nl + "where 1 = 0;", b)
    finsi
  cas acte = "alter"
    EX_SOURCE(b, n.sch, n.nom)
  cas acte = "create"
    EX_SCRIPT(n.nom + ".sql", EX_SCRIPT_TABLE(b, n.sch, n.nom), b)
  cas acte = "drop"
    locale tg = {table = "table", vue = "view", proc = "procedure", fonc = "function", trig = "trigger"}
    EX_SCRIPT("suppression.sql", "drop " + tg[majuscule(n.genre)] + " " + full + ";", b)
  cas acte = "exec" ou acte = "dbg"
    locale p = SV_L("select p.name, t.name, p.is_output from sys.parameters p join sys.types t on t.user_type_id = p.user_type_id where p.name <> '' and p.object_id = object_id(" + LT(full) + ") order by p.parameter_id", b)
    locale t = ""
    pour chaque r dans p
      si r[3] = "1"
        t += "declare " + r[1] + " sql_variant;" + nl
      finsi
    suivant
    t += "exec " + full
    pour j = 1 a #p
      t += sisinon(j > 1, ",", "") + nl + "    " + p[j][1] + " = " + sisinon(p[j][3] = "1", p[j][1] + " output", "null") + "   -- " + p[j][2]
    suivant
    EX_SCRIPT(n.nom + ".sql", remplacertexte(t, "   -- ", "   -- "), b)
    si acte = "dbg"
      si #p = 0
        SV_EXECUTER(vrai)
      sinon
        SV_DIRE("Renseignez les paramètres, puis Alt+F5 (⚑ Déboguer).")
      finsi
    finsi
  cas acte = "luc"
    EX_SCRIPT("lucene_" + n.nom + ".sql", EX_LUCENE(n), b)
  cas acte = "newluc"
    EX_SCRIPT("lucene.sql", "create lucene index lx_nom on dbo.MaTable" + nl + "    (Id, Titre, Texte);   -- la clé, puis les champs", b)
  cas acte = "ft"
    locale k = EX_CLE_ET_TEXTES(n)
    locale ik = SV_L("select top 1 i.name from sys.indexes i where i.is_unique = 1 and i.object_id = object_id(" + LT(full) + ") order by i.index_id", b)
    EX_SCRIPT("texte_" + n.nom + ".sql", "create fulltext index on " + full + " (" + EX_NOMS(k.textes) + ")" + nl + "    key index " + sisinon(#ik > 0, CR(ik[1][1]), "index_unique") + ";" + nl + ;
              "go" + nl + "select *" + nl + "from " + full + nl + "where contains(*, N'mot');", b)
  cas commencepar(acte, "imp:")
    EX_SCRIPT("import_" + n.nom + ".sql", EX_IMPORTER(n, souschaine(acte, 5)), b)
  cas acte = "ident"
    EX_SCRIPT("identity_" + n.nom + ".sql", "dbcc checkident(" + souschaine(LT(full), 2) + ", noreseed);" + nl + "-- dbcc checkident(" + souschaine(LT(full), 2) + ", reseed, 0);", b)
  cas acte = "sauve"
    EX_SCRIPT("sauvegarde.sql", "backup database " + CR(b) + nl + "to disk = '" + b + "'" + nl + "with init, stats = 10;", b)
  cas acte = "sauvediff"
    EX_SCRIPT("sauvegarde.sql", "backup database " + CR(b) + nl + "to disk = '" + b + "_diff'" + nl + "with differential, init, stats = 10;", b)
  cas acte = "sauvelog"
    EX_SCRIPT("journal.sql", EX_REMPLIR(EX_SQL_JOURNAL(), b), b)
  cas acte = "instant"
    EX_SCRIPT("restauration.sql", EX_REMPLIR(EX_SQL_INSTANT(), b), "master")
  cas acte = "restaure"
    EX_SCRIPT("restauration.sql", "restore database " + CR(b + "_copie") + nl + "from disk = '" + b + "'" + nl + "with stats = 10;", "master")
  cas acte = "controle"
    EX_SCRIPT("controle.sql", "dbcc checkdb;   -- tables, index, index inversés", b)
  cas acte = "compacte"
    EX_SCRIPT("compactage.sql", "exec sp_atlas_compacter;", b)
  cas acte = "fichier"
    EX_SCRIPT("fichier.sql", EX_OUTILS()[3][2][1][3], b)
  cas acte = "cherche"
    locale q = ui.demander("Recherche Lucene dans " + n.nom + "  (+exigé -exclu champ:mot mot* mot~1 " + car(34) + "une phrase" + car(34) + "~2)", "")
    si q <> nul et rogner(q) <> ""
      EX_LANCER("recherche.sql", "select *" + nl + "from lucene(" + CR(n.nom) + ", " + LT(rogner(q)) + ", 1)" + nl + "order by score desc;", b)
    finsi
  cas acte = "exemples"
    locale c = SV_L("select c.column_name from sys.lucene_index_columns c join sys.lucene_indexes i on i.index_id = c.index_id where i.name = " + LT(n.nom) + " and c.is_key = 0 order by c.index_column_id", b)
    locale f = sisinon(#c > 0, c[1][1], "champ")
    locale t = ""
    pour chaque x dans {{"chat", "le mot, dans n'importe quel champ"}, {"+chat -chien", "l'un exigé, l'autre exclu"}, {f + ":chat AND " + f + ":noir", "dans un champ précis"}, ;
                        {car(34) + "chat noir" + car(34) + "~2", "les mots à deux places l'un de l'autre"}, {"chat*", "les mots qui commencent ainsi"}, {"chta~1", "à une faute près"}, {f + ":chat^3 OR chien", "le premier compte triple"}}
      t += "-- " + x[2] + nl + "select * from lucene(" + CR(n.nom) + ", " + LT(x[1]) + ", 1) order by score desc;" + nl
    suivant
    EX_SCRIPT("exemples.sql", t, b)
  cas acte = "dropluc"
    locale o = SV_L("select object_name from sys.lucene_indexes where name = " + LT(n.nom), b)
    EX_SCRIPT("suppression.sql", "drop lucene index " + CR(n.nom) + " on " + sisinon(#o > 0, EX_NOMS_POINT(o[1][1]), "?") + ";", b)
  cas acte = "voirxsd"
    SV_TEXTE_FENETRE(n.nom + ".xsd", SV_AERE(SV_L("select cast(xml_schema_namespace(" + LT(n.sch) + ", " + LT(n.nom) + ") as nvarchar(max))", b)[1][1]))
  cas acte = "essaixsd"
    EX_SCRIPT("controle_" + n.nom + ".sql", "declare @x xml(" + full + ") = N'<racine/>';" + nl + "select @x as Document;", b)
  cas acte = "dropxsd"
    EX_SCRIPT("suppression.sql", "drop xml schema collection " + full + ";", b)
  cas acte = "newxsd"
    EX_SCRIPT("schema.sql", EX_MODELE_XSD(), b)
  cas acte = "topsyn"
    EX_LANCER(n.nom + ".sql", "select top (1000) *" + nl + "from " + CR(n.nom) + ";", b)
  cas acte = "dropsyn"
    EX_SCRIPT("suppression.sql", "drop synonym " + CR(n.nom) + ";", b)
  cas acte = "deft"
    EX_SCRIPT(n.nom + ".sql", SV_L("select m.definition from sys." + sisinon(n.genre = "tsrv" et non SV.nim, "server_sql_modules m join sys.server_triggers", "sql_modules m join sys.triggers") + ;
              " t on t.object_id = m.object_id where t.name = " + LT(n.nom), sisinon(b = "", "master", b))[1][1], b)
  cas acte = "actif"
    EX_SCRIPT("declencheur.sql", sisinon(n.extra = "désactivé", "enable", "disable") + " trigger " + CR(n.nom) + " on " + sisinon(n.genre = "tdb", "database", "all server") + ";", b)
  cas acte = "dropt"
    EX_SCRIPT("suppression.sql", "drop trigger " + CR(n.nom) + " on " + sisinon(n.genre = "tdb", "database", "all server") + ";", b)
  cas acte = "newddl"
    EX_SCRIPT("declencheur.sql", "create trigger garde on database" + nl + "for drop_table, alter_table" + nl + "as" + nl + "begin" + nl + ;
              "    print eventdata().value('(/EVENT_INSTANCE/TSQLCommand/CommandText)[1]', 'nvarchar(max)');" + nl + "end;", b)
  cas acte = "newlogon"
    EX_SCRIPT("connexion.sql", "-- s'il refuse tout le monde : relancer le serveur avec --declencheurs_connexion=non" + nl + "create trigger filtre on all server" + nl + "for logon" + nl + "as" + nl + ;
              "if original_login() = 'invite' and datepart(hour, getdate()) not between 8 and 18" + nl + "    rollback;", "master")
  cas acte = "debloque"
    && agit dès la saisie : aucun mot de passe ne reste dans un onglet
    locale x = ui.demandersecret("Nouveau mot de passe de " + n.nom + " (vide : garder l'actuel)")
    si x <> nul
      x = EX_SECRET(x)
      si x = ""
        si non SV.nim
          erreur "SQL Server exige un mot de passe pour débloquer."
        finsi
        SV_Q("exec sp_atlas_blocages @liberer = " + LT(n.nom), nul)
      sinon
        SV_Q("alter login " + CR(n.nom) + " with password = " + LT(x) + " unlock", nul)
      finsi
      SV_DIRE("Compte débloqué : " + n.nom)
    finsi
  cas acte = "mdp"
    locale x = ui.demandersecret("Nouveau mot de passe de " + n.nom)
    si x <> nul et EX_SECRET(x) <> ""
      SV_Q("alter login " + CR(n.nom) + " with password = " + LT(EX_SECRET(x)), nul)
      SV_DIRE("Mot de passe changé : " + n.nom)
    finsi
  cas acte = "desact"
    EX_SCRIPT("compte.sql", "alter login " + CR(n.nom) + " disable;", "master")
  cas acte = "newcompte"
    EX_SCRIPT("compte.sql", "create login lecteur with password = N'à changer';" + nl + "go" + nl + "use MaBase;" + nl + "create user lecteur for login lecteur;" + nl + "alter role db_datareader add member lecteur;", "master")
  cas acte = "blocages"
    EX_LANCER("blocages.sql", "exec sp_atlas_blocages;   -- @liberer = N'compte', une adresse, ou '*'", "master")
  cas acte = "lireaudit"
    locale r = SV_L("select log_file_path from sys.server_file_audits where name = " + LT(n.nom), nul)
    locale f = sisinon(#r > 0, r[1][1], "")
    si f <> "" et non finitpar(f, "/") et non finitpar(f, car(92))
      f += "/"
    finsi
    EX_LANCER("audit_" + n.nom + ".sql", "select top (1000) event_time, action_id, succeeded, server_principal_name, database_name, object_name, statement" + nl + ;
              "from sys.fn_get_audit_file(" + LT(f + n.nom + "*.sqlaudit") + ", default, default)" + nl + "order by event_time desc;", "master")
  cas acte = "etataudit"
    EX_SCRIPT("audit.sql", "alter server audit " + CR(n.nom) + " with (state = " + sisinon(n.extra = "actif", "off", "on") + ");", "master")
  cas acte = "lance" ou acte = "stoppe"
    EX_LANCER("travail.sql", "exec msdb.dbo.sp_" + sisinon(acte = "lance", "start", "stop") + "_job " + LT(n.nom) + ";", "msdb")
  cas acte = "histo"
    EX_LANCER("historique.sql", "select top (200) msdb.dbo.agent_datetime(h.run_date, h.run_time) as Debut, h.step_id as Etape, h.step_name as Nom," + nl + ;
              "    choose(h.run_status + 1, 'échec', 'réussi', 'reprise', 'arrêté') as Issue, h.run_duration as Duree, h.message as Message" + nl + ;
              "from msdb.dbo.sysjobhistory h" + nl + "join msdb.dbo.sysjobs j on j.job_id = h.job_id" + nl + "where j.name = " + LT(n.nom) + nl + "order by h.instance_id desc;", "msdb")
  cas acte = "etapes"
    EX_LANCER("etapes.sql", "exec msdb.dbo.sp_help_jobstep @job_name = " + LT(n.nom) + ";" + nl + "exec msdb.dbo.sp_help_jobschedule @job_name = " + LT(n.nom) + ";", "msdb")
  cas acte = "suspend"
    EX_SCRIPT("travail.sql", "exec msdb.dbo.sp_update_job @job_name = " + LT(n.nom) + ", @enabled = " + sisinon(n.extra = "suspendu", "1", "0") + ";", "msdb")
  cas acte = "droptrav"
    EX_SCRIPT("suppression.sql", "exec msdb.dbo.sp_delete_job @job_name = " + LT(n.nom) + ";", "msdb")
  cas acte = "newtrav"
    EX_SCRIPT("travail.sql", EX_SQL_TRAVAIL(), "msdb")
  cas acte = "dropaudit"
    EX_SCRIPT("suppression.sql", "alter server audit " + CR(n.nom) + " with (state = off);" + nl + "drop server audit " + CR(n.nom) + ";", "master")
  cas acte = "newaudit"
    EX_SCRIPT("audit.sql", EX_MODELE_AUDIT(), "master")
  cas acte = "liequery"
    EX_SCRIPT(n.nom + ".sql", "select * from openquery(" + CR(n.nom) + ", 'select name from sys.databases');" + nl + "-- ou : select * from " + CR(n.nom) + ".MaBase.dbo.MaTable;", SV.cnx.base)
  cas acte = "lietran"
    EX_SCRIPT(n.nom + ".sql", "set xact_abort on;" + nl + "begin distributed transaction;" + nl + "    update dbo.Compte set Solde = Solde - 100 where Id = 1;" + nl + ;
              "    update " + CR(n.nom) + ".MaBase.dbo.Compte set Solde = Solde + 100 where Id = 1;" + nl + "commit;", SV.cnx.base)
  cas acte = "droplie"
    EX_SCRIPT("suppression.sql", "exec sp_dropserver @server = " + LT(n.nom) + ", @droplogins = 'droplogins';", "master")
  cas acte = "newlie"
    EX_SCRIPT("serveur_lie.sql", "exec sp_addlinkedserver @server = N'DISTANT', @srvproduct = N'', @provider = N'MSOLEDBSQL', @datasrc = N'127.0.0.1,1433';" + nl + ;
              "exec sp_addlinkedsrvlogin @rmtsrvname = N'DISTANT', @useself = 'false', @rmtuser = N'sa', @rmtpassword = N'à changer';", "master")
  cas acte = "reparties"
    EX_LANCER("reparties.sql", "exec sp_atlas_reparties;", "master")
  cas acte = "new"
    SV_NOUVEAU("", "", sisinon(b = "", SV.cnx.base, b))
  cas acte = "carte"
    EX_VERS_CARTE(b)
  cas acte = "sources"
    EX_SOURCES()
  cas acte = "licence"
    EX_LANCER("licence.sql", "exec sp_licence;", "master")
  autrement
    EX_ACTUALISER_EV(nul)
  fincas
retourner

fonction EX_SECRET(x)
  && demandersecret rend un texte, ou {valeur, mémoriser}
  si type(x) = "table"
    retourner sisinon(x.valeur = nul, "", x.valeur)
  finsi
retourner chaine(x)

fonction EX_NOMS(l)
  locale r = {}
  pour chaque x dans l
    inserer(r, CR(x))
  suivant
retourner joindre(r, ", ")

fonction EX_NOMS_POINT(n)
  locale r = {}
  pour chaque x dans decouper(n, ".")
    inserer(r, CR(x))
  suivant
retourner joindre(r, ".")

fonction EX_REMPLIR(t, b)
retourner remplacertexte(remplacertexte(remplacertexte(t, "{base}", CR(b)), "{copie}", CR(b + "_copie")), "{nom}", b)

fonction EX_CLE_ET_TEXTES(n)
  locale oid = "object_id(" + LT(CR(n.sch) + "." + CR(n.nom)) + ")"
  locale r = {cle = nul, textes = {}}
  pour chaque x dans SV_L("select c.name, t.name, case when exists (select * from sys.indexes i join sys.index_columns k on k.object_id = i.object_id and k.index_id = i.index_id where i.object_id = c.object_id and i.is_unique = 1 and k.column_id = c.column_id) then 1 else 0 end from sys.columns c join sys.types t on t.user_type_id = c.user_type_id where c.object_id = " + oid + " order by c.column_id", n.base)
    si x[3] = "1" et r.cle = nul
      r.cle = x[1]
    sinonsi "|" + x[2] + "|" $ "|char|varchar|nchar|nvarchar|text|ntext|xml|"
      inserer(r.textes, x[1])
    finsi
  suivant
  si r.cle = nul
    r.cle = "cle"
  finsi
  si #r.textes = 0
    r.textes = {"champ"}
  finsi
retourner r

fonction EX_LUCENE(n)
  locale k = EX_CLE_ET_TEXTES(n)
  locale nom = "lx_" + n.nom
  locale nl = car(10)
retourner "create lucene index " + CR(nom) + " on " + CR(n.sch) + "." + CR(n.nom) + nl + "    (" + CR(k.cle) + ", " + EX_NOMS(k.textes) + ");" + nl + "go" + nl + ;
          "-- +mot exigé, -mot exclu, champ:mot, mot*, mot~1, " + car(34) + "une phrase" + car(34) + nl + "select *" + nl + "from lucene(" + CR(nom) + ", N'mot', 1)" + nl + "order by score desc;"

fonction EX_IMPORTER(n, quoi)
  locale nl = car(10)
  locale t = ""
  faire cas
  cas quoi = "csv"
    t = n.nom + ".csv'" + nl + "with (format = 'CSV', firstrow = 2, fieldterminator = ';', maxerrors = 0);"
  cas quoi = "natif"
    t = n.nom + ".bcp'" + nl + "with (datafiletype = 'native', keepidentity);   -- fichier de « bcp … out -n »"
  cas quoi = "fmt"
    t = n.nom + ".txt'" + nl + "with (formatfile = '" + n.nom + ".fmt');   -- .fmt de bcp, ou format XML"
  autrement
    t = n.nom + ".parquet'" + nl + "with (format = 'PARQUET');   -- Zstandard, LZ4, Snappy, Gzip ou aucune compression"
  fincas
retourner "-- le fichier est lu par le serveur ; un chemin relatif part de son dossier d'imports" + nl + "bulk insert " + CR(n.sch) + "." + CR(n.nom) + " from '" + t

fonction EX_MODELE_XSD()
  locale r = {"create xml schema collection dbo.Commandes as N'", "<xs:schema xmlns:xs=" + car(34) + "http://www.w3.org/2001/XMLSchema" + car(34) + ">", ;
              "  <xs:element name='commandes'><xs:complexType><xs:sequence>", "      <xs:element name='commande' maxOccurs='unbounded'><xs:complexType>", ;
              "        <xs:attribute name='id' type='xs:int' use='required'/>", "        <xs:attribute name='jour' type='xs:date'/>", "      </xs:complexType></xs:element>", ;
              "    </xs:sequence></xs:complexType>"}
  si SV.nim
    inserer(r, "    <xs:unique name='Numero'><xs:selector xpath='commande'/><xs:field xpath='@id'/></xs:unique>")
  finsi
  inserer(r, "  </xs:element>")
  inserer(r, "</xs:schema>';")
  && dans la chaîne T-SQL, les attributs sont entre guillemets
  pour i = 2 a #r - 1
    r[i] = remplacertexte(r[i], "'", car(34))
  suivant
retourner joindre(r, car(10))

fonction EX_MODELE_AUDIT()
retourner joindre({"create server audit Suivi", "    to file (filepath = 'audits', maxsize = 50 MB, max_rollover_files = 10);", ;
                   "create server audit specification SuiviServeur for server audit Suivi", "    add (failed_login_group), add (server_principal_change_group)", ;
                   "    with (state = on);", "alter server audit Suivi with (state = on);", "go", "use MaBase;", ;
                   "create database audit specification SuiviBase for server audit Suivi", "    add (delete, update on dbo.MaTable by public)", "    with (state = on);"}, car(10))

fonction EX_SQL_JOURNAL()
retourner "declare @f nvarchar(200) = N'{nom}_journal_' + format(sysdatetime(), 'yyyyMMdd_HHmmss');" + car(10) + ;
      "backup log {base} to disk = @f;"

fonction EX_SQL_INSTANT()
retourner "restore headeronly from disk = '{nom}';" + car(10) + ;
      "-- la complète, la différentielle s'il y en a une, puis chaque journal dans l'ordre" + car(10) + ;
      "restore database {copie} from disk = '{nom}' with norecovery;" + car(10) + ;
      "-- restore database {copie} from disk = '{nom}_diff' with norecovery;" + car(10) + ;
      "restore log {copie} from disk = '{nom}_journal_…' with norecovery;" + car(10) + ;
      "restore log {copie} from disk = '{nom}_journal_…' with stopat = '2026-01-01T12:00:00', recovery;"

fonction EX_SQL_TRAVAIL()
retourner "exec msdb.dbo.sp_add_job @job_name = N'Entretien de nuit';" + car(10) + ;
      "exec msdb.dbo.sp_add_jobstep @job_name = N'Entretien de nuit', @step_name = N'sauvegarde'," + car(10) + ;
      "    @database_name = N'MaBase', @on_success_action = 3,   -- étape suivante" + car(10) + ;
      "    @command = N'backup database MaBase to disk = ''MaBase'' with init;';" + car(10) + ;
      "exec msdb.dbo.sp_add_jobstep @job_name = N'Entretien de nuit', @step_name = N'contrôle'," + car(10) + ;
      "    @database_name = N'MaBase', @command = N'dbcc checkdb;';" + car(10) + ;
      "exec msdb.dbo.sp_add_jobschedule @job_name = N'Entretien de nuit', @name = N'chaque nuit'," + car(10) + ;
      "    @freq_type = 4, @freq_interval = 1, @active_start_time = 23000;   -- 02:30:00" + car(10) + ;
      "exec msdb.dbo.sp_add_jobserver @job_name = N'Entretien de nuit';" + car(10) + ;
      "-- essai immédiat : exec msdb.dbo.sp_start_job N'Entretien de nuit';"

&&
&& Sources : module en version ALTER, script d'une table, définition sous le curseur
&&

fonction EX_TEXTE_MODULE(b, sch, nom)
  locale r = SV_L("select definition from sys.sql_modules where object_id = object_id(" + LT(CR(sch) + "." + CR(nom)) + ")", b)
  si #r = 0 ou r[1][1] = NUL0
    erreur "Définition introuvable : " + sch + "." + nom
  finsi
retourner r[1][1]

procedure EX_SOURCE(b, sch, nom)
  && ouvre le module prêt à être modifié, sans changer le nombre de lignes
  locale t = remplacertexte(EX_TEXTE_MODULE(b, sch, nom), car(13), "")
  locale h = SV_MODULE_DE(t)
  si h <> nul et h.verbe = "CREATE" et non h.oualter
    locale ls = decouper(t, car(10))
    locale p = position("create", minuscule(ls[h.ligne]))
    si p > 0
      ls[h.ligne] = gauche(ls[h.ligne], p - 1) + "ALTER" + souschaine(ls[h.ligne], p + 6)
      t = joindre(ls, car(10))
    finsi
  finsi
  EX_SCRIPT(sch + "." + nom + ".sql", t, b)
retourner

fonction EX_TYPE(t, lg, p, e)
  si finitpar(t, "char") ou finitpar(t, "binary")
    retourner t + "(" + sisinon(valeur(lg) < 0, "max", sisinon(commencepar(t, "n"), chaine(entier(valeur(lg) / 2)), lg)) + ")"
  finsi
  si t = "decimal" ou t = "numeric"
    retourner t + "(" + p + "," + e + ")"
  finsi
retourner t

fonction EX_SCRIPT_TABLE(b, sch, nom)
  locale oid = "object_id(" + LT(CR(sch) + "." + CR(nom)) + ")"
  locale l = {}
  pour chaque r dans SV_L("select c.name, t.name, c.max_length, c.precision, c.scale, c.is_nullable, c.is_identity, d.definition, cc.definition from sys.columns c join sys.types t on t.user_type_id = c.user_type_id left join sys.default_constraints d on d.parent_object_id = c.object_id and d.parent_column_id = c.column_id left join sys.computed_columns cc on cc.object_id = c.object_id and cc.column_id = c.column_id where c.object_id = " + oid + " order by c.column_id", b)
    si r[9] <> NUL0
      inserer(l, "    " + CR(r[1]) + " as " + r[9])
    sinon
      inserer(l, "    " + CR(r[1]) + " " + EX_TYPE(r[2], r[3], r[4], r[5]) + sisinon(r[7] = "1", " identity", "") + sisinon(r[6] = "1", " null", " not null") + sisinon(r[8] <> NUL0, " default " + r[8], ""))
    finsi
  suivant
  locale ix = {}
  locale ordre = {}
  pour chaque r dans SV_L("select i.name, i.is_primary_key, i.is_unique, lower(i.type_desc), c.name, k.is_descending_key, k.is_included_column from sys.indexes i join sys.index_columns k on k.object_id = i.object_id and k.index_id = i.index_id join sys.columns c on c.object_id = k.object_id and c.column_id = k.column_id where i.object_id = " + oid + " order by i.index_id, k.is_included_column, k.index_column_id", b)
    si ix[r[1]] = nul
      ix[r[1]] = {pk = r[2] = "1", k = {}, i = {}, h = sisinon(r[2] = "1", "constraint " + CR(r[1]) + " primary key " + r[4], ;
                  "create " + sisinon(r[3] = "1", "unique ", "") + r[4] + " index " + CR(r[1]) + " on " + CR(sch) + "." + CR(nom))}
      inserer(ordre, r[1])
    finsi
    si r[7] = "1"
      inserer(ix[r[1]].i, CR(r[5]))
    sinon
      inserer(ix[r[1]].k, CR(r[5]) + sisinon(r[6] = "1", " desc", ""))
    finsi
  suivant
  locale apres = ""
  pour chaque n dans ordre
    locale v = ix[n]
    si v.pk
      inserer(l, "    " + v.h + " (" + joindre(v.k, ", ") + ")")
    sinon
      apres += v.h + sisinon(#v.k > 0, " (" + joindre(v.k, ", ") + ")", "") + sisinon(#v.i > 0 et #v.k > 0, " include (" + joindre(v.i, ", ") + ")", "") + ";" + car(10)
    finsi
  suivant
retourner "create table " + CR(sch) + "." + CR(nom) + " (" + car(10) + joindre(l, "," + car(10)) + car(10) + ");" + car(10) + apres

procedure EX_DEFINITION(mot)
  && F12 : une table donne son script, un module son code en version ALTER
  locale w = rogner(remplacertexte(remplacertexte(sisinon(mot = nul, "", mot), "[", ""), "]", ""))
  si w = "" ou non SV_PRET()
    retourner
  finsi
  locale d = SV_DOC()
  locale b = sisinon(d = nul, SV.cnx.base, d.base)
  essayer
    && le nom seul peut appartenir à un autre schéma que dbo : on le cherche partout
    locale p = decouper(w, ".")
    locale r = SV_L("select schema_name(schema_id), name, rtrim(type) from sys.objects where " + ;
                    sisinon(#p > 1, "object_id = object_id(" + LT(w) + ")", "name = " + LT(w) + " and type in ('U','V','P','FN','IF','TF','TR') order by case when schema_name(schema_id) = 'dbo' then 0 else 1 end"), b)
    si #r = 0
      SV_DIRE("Objet inconnu : " + w)
    sinonsi r[1][3] = "U"
      EX_SCRIPT(r[1][2] + ".sql", EX_SCRIPT_TABLE(b, r[1][1], r[1][2]), b)
    sinon
      EX_SOURCE(b, r[1][1], r[1][2])
    finsi
  capturer e
    SV_DIRE(SV_MSG(e))
  finessayer
retourner

procedure EX_SOURCES()
  && sources AGPL du serveur joint, comme « console --sources »
  locale p = ui.enregistrerfichier{titre = "Dossier où copier les sources (un fichier LISEZMOI y sera créé)", nom = "sources-serveur.txt", filtre = "Texte|*.txt"}
  si p = nul
    retourner
  finsi
  locale d = remplacertexte(p, ".txt", "")
  locale n = 0
  pour chaque r dans SV_L("exec sp_sources", nul)
    locale rel = remplacertexte(r[1], car(92), "/")
    si contient(rel, "..") ou commencepar(rel, "/") ou contient(rel, ":")
      boucler
    finsi
    locale c = fichier.joindre(d, rel)
    fichier.creerdossier(fichier.dossier(c))
    fichier.ecrire(c, sisinon(r[3] = NUL0, "", r[3]))
    n += 1
  suivant
  SV_DIRE(n + " fichiers écrits dans " + d)
retourner

&&
&& Outils (F2)
&&

fonction EX_OUTILS()
  && familles d'outils : {titre, {{libellé, nom du script, SQL, serveur Nim seulement, exécuté tout de suite}, …}}
  globale ex_outils_cache
  si ex_outils_cache <> nul
    retourner ex_outils_cache
  finsi
  ex_outils_cache = {}
  locale l = {}
  inserer(l, {"Sessions et verrous", "verrous", "exec sp_atlas_verrous;", vrai, vrai})
  inserer(l, {"Transactions ouvertes", "transactions", "exec sp_atlas_transactions;", vrai, vrai})
  inserer(l, {"Transactions réparties", "reparties", "exec sp_atlas_reparties;", vrai, vrai})
  inserer(l, {"Requêtes les plus coûteuses", "historique", "exec sp_atlas_historique;", vrai, vrai})
  inserer(l, {"Échecs de connexion et blocages", "blocages", "exec sp_atlas_blocages;", vrai, vrai})
  inserer(l, {"Index Lucene : lignes, taille, retard", "lucene", "select name, object_name, fields, documents, size_on_disk / 1024 as Ko, pending as a_relire" + car(10) + ;
      "from sys.lucene_indexes;", vrai, vrai})
  inserer(l, {"Sauvegardes faites", "sauvegardes", "select database_name, type, backup_finish_date, backup_size / 1024 as Ko, physical_device_name" + car(10) + ;
      "from msdb.dbo.backupset b join msdb.dbo.backupmediafamily m on m.media_set_id = b.media_set_id" + car(10) + ;
      "order by backup_set_id desc;", faux, vrai})
  inserer(l, {"Espace occupé", "espace", "exec sp_atlas_stockage;", vrai, vrai})
  inserer(l, {"Connexions en cours", "connexions", "select session_id, login_name, host_name, program_name, status" + car(10) + ;
      "from sys.dm_exec_sessions;", faux, vrai})
  inserer(ex_outils_cache, {"Surveiller", l})
  l = {}
  inserer(l, {"Contrôler la base", "controle", "dbcc checkdb;", faux, faux})
  inserer(l, {"Point de contrôle", "point", "checkpoint;", faux, faux})
  inserer(l, {"Recompacter le fichier de données", "compactage", "exec sp_atlas_compacter;", vrai, faux})
  inserer(l, {"Sauvegarder la base", "sauvegarde", "backup database {base} to disk = '{nom}' with init, stats = 10;", faux, faux})
  inserer(l, {"Sauvegarder les changements seuls", "differentielle", "backup database {base} to disk = '{nom}_diff' with differential, init, stats = 10;", faux, faux})
  inserer(l, {"Sauvegarder le journal", "journal", "declare @f nvarchar(200) = N'{nom}_journal_' + format(sysdatetime(), 'yyyyMMdd_HHmmss');" + car(10) + ;
      "backup log {base} to disk = @f;", faux, faux})
  inserer(l, {"Revenir à un instant", "instant", "restore headeronly from disk = '{nom}';" + car(10) + ;
      "-- la complète, la différentielle s'il y en a une, puis chaque journal dans l'ordre" + car(10) + ;
      "restore database {copie} from disk = '{nom}' with norecovery;" + car(10) + ;
      "-- restore database {copie} from disk = '{nom}_diff' with norecovery;" + car(10) + ;
      "restore log {copie} from disk = '{nom}_journal_…' with norecovery;" + car(10) + ;
      "restore log {copie} from disk = '{nom}_journal_…' with stopat = '2026-01-01T12:00:00', recovery;", faux, faux})
  inserer(l, {"Restaurer un .bak de SQL Server", "bak", "restore headeronly from disk = 'C:\\chemin\\base.bak';" + car(10) + ;
      "restore filelistonly from disk = 'C:\\chemin\\base.bak';" + car(10) + ;
      "restore database MaBase from disk = 'C:\\chemin\\base.bak' with stats = 10;", vrai, faux})
  inserer(ex_outils_cache, {"Entretenir", l})
  l = {}
  inserer(l, {"Interroger un fichier Parquet ou CSV", "fichier", "select top (100) *" + car(10) + ;
      "from openrowset(bulk 'fichier.parquet', format = 'PARQUET') as f;" + car(10) + ;
      "go" + car(10) + ;
      "select top (100) *" + car(10) + ;
      "from openrowset(bulk 'fichier.csv', format = 'CSV', firstrow = 2, fieldterminator = ';')" + car(10) + ;
      "    with (Code int, Libelle nvarchar(100), Prix decimal(9,2)) as f;", faux, faux})
  inserer(l, {"Fichier de format (.fmt)", "modele.fmt", "14.0" + car(10) + ;
      "3" + car(10) + ;
      "1  SQLCHAR  0  0  \";\"     1  Code     \"\"" + car(10) + ;
      "2  SQLCHAR  0  0  \";\"     0  Ignore   \"\"" + car(10) + ;
      "3  SQLCHAR  0  0  \"\\r\\n\"  2  Libelle  French_CI_AS" + car(10) + ;
      "", faux, faux})
  inserer(l, {"Contrôler du XML : validate", "validate", "declare @x xml(dbo.Commandes) = N'<commandes><commande id=\"1\"/></commandes>';" + car(10) + ;
      "select @x.query('validate {<commandes><commande id=\"{2 + 3}\"/></commandes>}') as Controle;", vrai, faux})
  inserer(l, {"Choisir selon un type : typeswitch", "typeswitch", "declare @x xml = N'<r><n>5</n><n>douze</n></r>';" + car(10) + ;
      "select @x.query('for $n in /r/n return" + car(10) + ;
      "    typeswitch (if (number($n) = number($n)) then number($n) else string($n))" + car(10) + ;
      "        case $v as xs:double return <nombre>{$v}</nombre>" + car(10) + ;
      "        default $v return <texte>{$v}</texte>') as Resultat;", faux, faux})
  inserer(l, {"Colonne json : lire, modifier, chercher", "json", "create table dbo.Fiche(Id int primary key, Doc json not null);" + car(10) + ;
      "insert dbo.Fiche values (1, N'{\"nom\":\"Ada\",\"tags\":[\"vip\",\"paris\"],\"age\":36}');" + car(10) + ;
      "update dbo.Fiche set Doc.modify('$.age', 37) where Id = 1;" + car(10) + ;
      "select json_value(Doc, '$.nom') as Nom, json_value(Doc, '$.age' returning int) as Age, json_contains(Doc, 'vip', '$.tags[*]') as Vip" + car(10) + ;
      "from dbo.Fiche" + car(10) + ;
      "where json_value(Doc, '$.age' returning int) between 30 and 40;", faux, faux})
  inserer(l, {"Vecteurs : les plus proches", "vecteurs", "declare @q vector(3) = '[1, 0.1, 0]';" + car(10) + ;
      "select a.Id, s.distance" + car(10) + ;
      "from vector_search(table = dbo.Article as a, column = Sens, similar_to = @q, metric = 'cosine', top_n = 10) as s" + car(10) + ;
      "order by s.distance;", faux, faux})
  inserer(l, {"Index de vecteurs, de formes et de JSON", "index", "create vector index vx_Sens on dbo.Article(Sens) with (metric = 'cosine', type = 'DiskANN');" + car(10) + ;
      "create spatial index gx_Pos on dbo.Lieu(Pos);" + car(10) + ;
      "create json index jx_Doc on dbo.Fiche(Doc) for ('$.nom', '$.tags');", faux, faux})
  inserer(l, {"Toutes les formes d'un mot", "racines", "create fulltext index on dbo.Article(Titre language 1036) key index PK_Article;" + car(10) + ;
      "go" + car(10) + ;
      "select * from dbo.Article where freetext(Titre, N'chanter');   -- chante, chantait, chanteront…" + car(10) + ;
      "select * from dbo.Article where contains(Titre, N'formsof(inflectional, cheval)');", faux, faux})
  inserer(l, {"Plan au format de SQL Server", "plan", "set showplan_xml on;" + car(10) + ;
      "go" + car(10) + ;
      "select name from sys.tables order by name;   -- montrée, non exécutée ; enregistrée en .sqlplan, SSMS la dessine" + car(10) + ;
      "go" + car(10) + ;
      "set showplan_xml off;", faux, faux})
  inserer(l, {"Travail planifié (SQL Agent)", "travail", "exec msdb.dbo.sp_add_job @job_name = N'Entretien de nuit';" + car(10) + ;
      "exec msdb.dbo.sp_add_jobstep @job_name = N'Entretien de nuit', @step_name = N'sauvegarde'," + car(10) + ;
      "    @database_name = N'MaBase', @on_success_action = 3,   -- étape suivante" + car(10) + ;
      "    @command = N'backup database MaBase to disk = ''MaBase'' with init;';" + car(10) + ;
      "exec msdb.dbo.sp_add_jobstep @job_name = N'Entretien de nuit', @step_name = N'contrôle'," + car(10) + ;
      "    @database_name = N'MaBase', @command = N'dbcc checkdb;';" + car(10) + ;
      "exec msdb.dbo.sp_add_jobschedule @job_name = N'Entretien de nuit', @name = N'chaque nuit'," + car(10) + ;
      "    @freq_type = 4, @freq_interval = 1, @active_start_time = 23000;   -- 02:30:00" + car(10) + ;
      "exec msdb.dbo.sp_add_jobserver @job_name = N'Entretien de nuit';" + car(10) + ;
      "-- essai immédiat : exec msdb.dbo.sp_start_job N'Entretien de nuit';", faux, faux})
  inserer(l, {"Géographie : distances et zones", "geographie", "declare @ici geography = geography::Point(48.8566, 2.3522, 4326);   -- latitude, longitude" + car(10) + ;
      "declare @zone geography = @ici.STBuffer(5000);                       -- mètres" + car(10) + ;
      "select Nom, Pos.Lat as Latitude, Pos.Long as Longitude, Pos.STDistance(@ici) as Metres, Pos.STAsText() as Texte" + car(10) + ;
      "from dbo.Lieu" + car(10) + ;
      "where Pos.STIntersects(@zone) = 1" + car(10) + ;
      "order by Metres;" + car(10) + ;
      "-- les trois plus proches : un index spatial suffit, sans filtre" + car(10) + ;
      "select top (3) Nom, Pos.STDistance(@ici) as Metres from dbo.Lieu" + car(10) + ;
      "where Pos.STDistance(@ici) is not null order by Pos.STDistance(@ici);", faux, faux})
  inserer(l, {"Transaction répartie", "repartie", "set xact_abort on;" + car(10) + ;
      "begin distributed transaction;" + car(10) + ;
      "    update dbo.Compte set Solde = Solde - 100 where Id = 1;" + car(10) + ;
      "    update DISTANT.MaBase.dbo.Compte set Solde = Solde + 100 where Id = 1;" + car(10) + ;
      "commit;", faux, faux})
  inserer(l, {"Modifier sous un curseur", "curseur", "declare c cursor for select Id, Prix from dbo.Produit for update of Prix;" + car(10) + ;
      "declare @id int, @p decimal(9,2);" + car(10) + ;
      "open c;" + car(10) + ;
      "fetch next from c into @id, @p;" + car(10) + ;
      "while @@fetch_status = 0" + car(10) + ;
      "begin" + car(10) + ;
      "    update dbo.Produit set Prix = @p * 1.1 where current of c;" + car(10) + ;
      "    fetch next from c into @id, @p;" + car(10) + ;
      "end;" + car(10) + ;
      "close c; deallocate c;", faux, faux})
  inserer(l, {"Chiffrer par phrase secrète", "chiffrer", "declare @c varbinary(8000) = encryptbypassphrase(N'ma phrase', N'un secret');" + car(10) + ;
      "select @c as Chiffre, cast(decryptbypassphrase(N'ma phrase', @c) as nvarchar(100)) as Clair;", faux, faux})
  inserer(ex_outils_cache, {"Modèles", l})
retourner ex_outils_cache

procedure EX_OUTILS_EV(ev)
  si non SV_PRET()
    retourner
  finsi
  && une petite fenêtre : familles à gauche, outils à droite, aperçu dessous
  locale f = ui.fenetre{titre = "Outils", largeur = 860, hauteur = 560, parent = fen, sombre = REG.sombre, disposition = "bordure"}
  EXO = {fen = f, noms = {}}
  locale s = f:ajouter(ui.separateur{vertical = vrai, position = 0.42})
  s.ancrage = "centre"
  EXO.arbre = s:ajouter(ui.arbre())
  pour chaque fam dans EX_OUTILS()
    EXO.arbre:ajouter({fam[1]})
    pour chaque o dans fam[2]
      si SV.nim ou non o[4]
        EXO.arbre:ajouter({fam[1], o[1]})
        EXO.noms[EX_CLE({fam[1], o[1]})] = o
      finsi
    suivant
    EXO.arbre:deplier({fam[1]})
  suivant
  EXO.arbre.surselection = @EX_OUTIL_CHOIX
  EXO.arbre.surdoubleclic = @EX_OUTIL_OK
  EXO.apercu = s:ajouter(ui.markdown("« Surveiller » s'exécute tout de suite : ce sont des lectures. Le reste ouvre un script à relire."))
  locale b = f:ajouter(ui.rangee())
  b.ancrage = "bas"
  locale e = b:ajouter(ui.etiquette(""))
  e.poids = 1
  locale bo = b:ajouter(ui.bouton("Ouvrir", {defaut = vrai}))
  bo.surclic = @EX_OUTIL_OK
  locale bf = b:ajouter(ui.bouton("Fermer", {annuler = vrai}))
  bf.surclic = @EX_OUTIL_FERMER
retourner

procedure EX_OUTIL_CHOIX(ev)
  locale o = EXO.noms[sisinon(ev.texte = nul, "", ev.texte)]
  EXO.sel = o
  si o <> nul
    EXO.apercu.valeur = "### " + o[1] + car(10) + car(10) + sisinon(o[5], "*S'exécute tout de suite.*", "*Ouvre un script à relire.*") + car(10) + car(10) + "```sql" + car(10) + o[3] + car(10) + "```"
  finsi
retourner

procedure EX_OUTIL_FERMER(ev)
  EXO.fen:fermer()
retourner

procedure EX_OUTIL_OK(ev)
  si EXO.sel <> nul
    locale o = EXO.sel
    EXO.fen:fermer()
    EX_OUTIL(o)
  finsi
retourner

procedure EX_OUTIL(o)
  si non SV_PRET()
    retourner
  finsi
  locale d = SV_DOC()
  locale b = sisinon(d = nul, SV.cnx.base, d.base)
  locale nom = sisinon(contient(o[2], "."), o[2], o[2] + ".sql")
  si o[5]
    EX_LANCER(nom, EX_REMPLIR(o[3], b), b)
  sinon
    EX_SCRIPT(nom, EX_REMPLIR(o[3], b), b)
  finsi
retourner

&&
&& Lien avec la carte
&&

procedure EX_VERS_CARTE(b)
  STATUT("Importation de la base " + b + " dans la carte…")
  locale n = IM_SERVEUR(b)
  RECHARGER()
  STU.cadre_initial = faux
  W.vues.valeur = 1
  VUE_CHANGEE(nul)
  STATUT(n + " objets importés depuis le serveur : carte, dépendances et analyses générées.")
retourner

fonction EX_CIBLE(id)
  && base et schéma d'origine d'un nœud importé : clé « base.schéma.nom »
  locale r = requete("select n.nom, n.sch, n.module, n.cle, n.genre, n.dialecte, s.genre as origine, s.chemin from noeuds n left join sources s on s.id = n.source where n.id = ?", id)
  si #r = 0
    retourner nul
  finsi
  locale x = r[1]
  locale c = {nom = x.nom, sch = sisinon(x.sch = nul ou x.sch = "", "dbo", x.sch), genre = x.genre, base = nul}
  si x.origine <> nul et commencepar(x.origine, "S") et x.chemin <> nul et contient(x.chemin, "/")
    locale p = decouper(x.chemin, "/")
    c.base = p[#p]
  finsi
retourner c

procedure EX_PUBLIER(doc)
  && publie le code d'un éditeur hybride sur le serveur, en CREATE OR ALTER
  si non SV_PRET()
    SV_MONTRER()
    retourner
  finsi
  locale t = BL_GENERER(doc.M, "tsql")
  locale c = sisinon(doc.id = nul, nul, EX_CIBLE(doc.id))
  locale b = sisinon(c = nul ou c.base = nul, SV.cnx.base, c.base)
  locale j = {}
  pour chaque x dans BL_JETONS(t)
    si x.k <> "C"
      inserer(j, x)
      si #j > 3
        sortir
      finsi
    finsi
  suivant
  si #j > 1 et j[1].u = "CREATE" et j[2].u <> "OR"
    locale ls = decouper(t, car(10))
    locale p = position("create", minuscule(ls[j[1].l]))
    ls[j[1].l] = gauche(ls[j[1].l], p - 1) + "CREATE OR ALTER" + souschaine(ls[j[1].l], p + 6)
    t = joindre(ls, car(10))
  finsi
  EX_SCRIPT(doc.titre_base + ".sql", t, b)
  SV_DIRE("Relisez, puis F5 : l'objet sera créé ou modifié dans la base " + b + ".")
retourner
