&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : catalogue visuel — genres de nœuds, couches de la carte, familles de
&& blocs (couleur, icône, paramètres, SQL associé) et palette du mode sombre.

&&
&& Thème « verre liquide » (sombre / clair)
&&

fonction TH()
  globale th_cache
  si th_cache <> nul et th_cache.sombre = REG.sombre
    retourner th_cache
  finsi
  si REG.sombre
    th_cache = {sombre = vrai, fond1 = "#070B16", fond2 = "#0F172A", grille = "#1E293B", texte = "#E2E8F0", texte2 = "#94A3B8", ;
                texte3 = "#64748B", verre = "#FFFFFF", verre_op = 0.045, bord = "#FFFFFF", bord_op = 0.12, carte = "#111827", ;
                carte_op = 0.86, accent = "#38BDF8", accent2 = "#A78BFA", amont = "#22D3EE", aval = "#FBBF24", ;
                danger = "#F87171", ok = "#4ADE80", ombre = "#000000", code = "#CBD5E1", selection = "#38BDF8"}
  sinon
    th_cache = {sombre = faux, fond1 = "#EEF2F7", fond2 = "#F8FAFC", grille = "#DCE3EC", texte = "#0F172A", texte2 = "#475569", ;
                texte3 = "#94A3B8", verre = "#FFFFFF", verre_op = 0.55, bord = "#0F172A", bord_op = 0.12, carte = "#FFFFFF", ;
                carte_op = 0.92, accent = "#0284C7", accent2 = "#7C3AED", amont = "#0891B2", aval = "#D97706", ;
                danger = "#DC2626", ok = "#16A34A", ombre = "#64748B", code = "#334155", selection = "#0284C7"}
  finsi
retourner th_cache

&&
&& Genres de nœuds
&&

fonction GENRES()
  globale genres_cache
  si genres_cache <> nul
    retourner genres_cache
  finsi
  && couche : rang de haut en bas sur la carte (API → procédures → fonctions → tables)
  genres_cache = {;
    ENTREPRISE = {lib = "Entreprise", ico = "◉", coul = "#38BDF8", couche = 0}, ;
    MODULE = {lib = "Module", ico = "▣", coul = "#818CF8", couche = 0}, ;
    SOUSMODULE = {lib = "Sous-module", ico = "▤", coul = "#A78BFA", couche = 0}, ;
    API = {lib = "API", ico = "⇆", coul = "#F472B6", couche = 1}, ;
    JOB = {lib = "Job planifié", ico = "◷", coul = "#FACC15", couche = 1}, ;
    ETL = {lib = "Flux ETL", ico = "⇶", coul = "#FB923C", couche = 1}, ;
    CONNECTEUR = {lib = "Connecteur", ico = "⌁", coul = "#2DD4BF", couche = 1}, ;
    PROCEDURE = {lib = "Procédure", ico = "▶", coul = "#8B5CF6", couche = 2}, ;
    PAQUETAGE = {lib = "Package", ico = "▦", coul = "#14B8A6", couche = 2}, ;
    DECLENCHEUR = {lib = "Déclencheur", ico = "⚡", coul = "#EC4899", couche = 2}, ;
    FONCTION = {lib = "Fonction", ico = "ƒ", coul = "#06B6D4", couche = 3}, ;
    VUE = {lib = "Vue", ico = "◈", coul = "#F87171", couche = 4}, ;
    VUE_MAT = {lib = "Vue matérialisée", ico = "◆", coul = "#FB7185", couche = 4}, ;
    TABLE = {lib = "Table", ico = "▦", coul = "#EF4444", couche = 5}, ;
    TYPE = {lib = "Type métier", ico = "◇", coul = "#A3E635", couche = 5}, ;
    SEQUENCE = {lib = "Séquence", ico = "#", coul = "#94A3B8", couche = 5}, ;
    FICHIER = {lib = "Fichier externe", ico = "▤", coul = "#EAB308", couche = 5}}
retourner genres_cache

fonction GENRE_INFO(g)
  locale i = GENRES()[majuscule(sisinon(g = nul, "", g))]
  si i = nul
    retourner {lib = sisinon(g = nul, "?", g), ico = "•", coul = "#94A3B8", couche = 5}
  finsi
retourner i

fonction COUCHES()
retourner {{n = 1, lib = "API · Jobs · ETL"}, {n = 2, lib = "Procédures"}, {n = 3, lib = "Fonctions"}, ;
           {n = 4, lib = "Vues"}, {n = 5, lib = "Tables · Fichiers · Types"}}

fonction EST_CONTENEUR(g)
  g = majuscule(sisinon(g = nul, "", g))
retourner g = "ENTREPRISE" ou g = "MODULE" ou g = "SOUSMODULE" ou g = "PAQUETAGE"

fonction A_DU_CODE(g)
  g = majuscule(sisinon(g = nul, "", g))
retourner g = "PROCEDURE" ou g = "FONCTION" ou g = "DECLENCHEUR" ou g = "VUE" ou g = "VUE_MAT" ou g = "API" ou ;
          g = "JOB" ou g = "ETL" ou g = "CONNECTEUR" ou g = "FICHIER"

&&
&& Niveaux de zoom
&&

fonction NIVEAUX()
retourner {"Entreprise", "Modules", "Sous-modules", "Objets SQL", "Flux", "Instructions SQL"}

&&
&& Familles de blocs (style Scratch)
&&

fonction FAMILLES()
  globale familles_cache
  si familles_cache <> nul
    retourner familles_cache
  finsi
  familles_cache = {;
    {cle = "SQL", lib = "SQL", coul = "#3B82F6", blocs = {"SELECT", "INSERT", "UPDATE", "DELETE", "MERGE", "UPSERT"}}, ;
    {cle = "CONTROLE", lib = "Contrôle", coul = "#22C55E", blocs = {"IF", "CASE", "TRY"}}, ;
    {cle = "BOUCLE", lib = "Boucles", coul = "#F97316", blocs = {"WHILE", "FOR", "FOREACH", "CURSOR"}}, ;
    {cle = "PROC", lib = "Procédures", coul = "#8B5CF6", blocs = {"CALL_PROC"}}, ;
    {cle = "FONC", lib = "Fonctions", coul = "#06B6D4", blocs = {"CALL_FUNC"}}, ;
    {cle = "DONNEES", lib = "Données", coul = "#EF4444", blocs = {"TABLE", "VIEW", "MATVIEW"}}, ;
    {cle = "ES", lib = "Entrées / sorties", coul = "#EAB308", blocs = {"CSV", "JSON", "XML", "REST", "EMAIL", "FTP"}}, ;
    {cle = "DIVERS", lib = "Instructions", coul = "#64748B", blocs = {"DECLARE", "SET", "TRANSACTION", "RETURN", "RAISE", "SQL"}}}
retourner familles_cache

fonction BLOC_TYPES()
  && genre de bloc -> {famille, lib, ico, desc, params (noms affichés et modifiables)}
  globale bloc_types_cache
  si bloc_types_cache <> nul
    retourner bloc_types_cache
  finsi
  locale t = {}
  t.SELECT = {fam = "SQL", lib = "SELECT", ico = "◧", desc = "Lit des lignes (projection, sources, filtre, regroupement, tri).", ;
              params = {"colonnes", "into", "from", "where", "groupby", "having", "orderby"}}
  t.INSERT = {fam = "SQL", lib = "INSERT", ico = "⊕", desc = "Ajoute des lignes dans une table.", params = {"cible", "colonnes", "source"}}
  t.UPDATE = {fam = "SQL", lib = "UPDATE", ico = "✎", desc = "Modifie des lignes existantes.", params = {"cible", "set", "from", "where"}}
  t.DELETE = {fam = "SQL", lib = "DELETE", ico = "⊖", desc = "Supprime des lignes.", params = {"cible", "from", "where"}}
  t.MERGE = {fam = "SQL", lib = "MERGE", ico = "⇋", desc = "Fusionne une source dans une table cible (insertion, mise à jour, suppression).", ;
             params = {"cible", "source", "on", "actions"}}
  t.UPSERT = {fam = "SQL", lib = "UPSERT", ico = "⇡", desc = "Insère ou met à jour selon une clé (ON CONFLICT, UPDATE OR INSERT…).", ;
              params = {"cible", "colonnes", "source", "cle"}}
  t.IF = {fam = "CONTROLE", lib = "IF / ELSE", ico = "◇", desc = "Exécute une branche selon une condition.", params = {"condition"}}
  t.CASE = {fam = "CONTROLE", lib = "CASE", ico = "☰", desc = "Choisit une branche parmi plusieurs conditions.", params = {}}
  t.TRY = {fam = "CONTROLE", lib = "TRY / CATCH", ico = "⛨", desc = "Exécute un bloc et intercepte ses erreurs.", params = {}}
  t.WHILE = {fam = "BOUCLE", lib = "WHILE", ico = "↻", desc = "Répète tant que la condition est vraie.", params = {"condition"}}
  t.FOR = {fam = "BOUCLE", lib = "FOR", ico = "⟳", desc = "Boucle sur un intervalle.", params = {"variable", "debut", "fin"}}
  t.FOREACH = {fam = "BOUCLE", lib = "FOREACH", ico = "⟲", desc = "Parcourt les lignes d'une requête.", params = {"requete", "variables"}}
  t.CURSOR = {fam = "BOUCLE", lib = "CURSOR", ico = "⤼", desc = "Curseur : lit une requête ligne à ligne.", params = {"curseur", "requete", "condition"}}
  t.CALL_PROC = {fam = "PROC", lib = "Call Procedure", ico = "▶", desc = "Appelle une procédure stockée.", params = {"procedure", "arguments"}}
  t.CALL_FUNC = {fam = "FONC", lib = "Call Function", ico = "ƒ", desc = "Appelle une fonction et range son résultat.", params = {"variable", "fonction", "arguments"}}
  t.TABLE = {fam = "DONNEES", lib = "Table", ico = "▦", desc = "Crée une table (temporaire ou permanente).", params = {"nom", "colonnes"}}
  t.VIEW = {fam = "DONNEES", lib = "View", ico = "◈", desc = "Crée ou remplace une vue.", params = {"nom", "requete"}}
  t.MATVIEW = {fam = "DONNEES", lib = "Materialized View", ico = "◆", desc = "Vue matérialisée (données précalculées).", params = {"nom", "requete"}}
  t.CSV = {fam = "ES", lib = "CSV", ico = "▤", desc = "Lit ou écrit un fichier CSV.", params = {"sens", "chemin", "objet"}}
  t.JSON = {fam = "ES", lib = "JSON", ico = "{}", desc = "Produit ou lit du JSON.", params = {"sens", "chemin", "objet"}}
  t.XML = {fam = "ES", lib = "XML", ico = "‹›", desc = "Produit ou lit du XML.", params = {"sens", "chemin", "objet"}}
  t.REST = {fam = "ES", lib = "REST", ico = "⇆", desc = "Appel ou point d'entrée HTTP.", params = {"methode", "url"}}
  t.EMAIL = {fam = "ES", lib = "EMAIL", ico = "✉", desc = "Envoie un courriel.", params = {"destinataires", "sujet"}}
  t.FTP = {fam = "ES", lib = "FTP", ico = "⇪", desc = "Dépose ou récupère un fichier par FTP.", params = {"sens", "chemin", "serveur"}}
  t.DECLARE = {fam = "DIVERS", lib = "DECLARE", ico = "≔", desc = "Déclare des variables.", params = {"variables"}}
  t.SET = {fam = "DIVERS", lib = "SET", ico = "=", desc = "Affecte une variable ou une option.", params = {"variable", "valeur"}}
  t.TRANSACTION = {fam = "DIVERS", lib = "Transaction", ico = "⧉", desc = "Début, validation ou annulation de transaction.", params = {"action"}}
  t.RETURN = {fam = "DIVERS", lib = "RETURN", ico = "⏎", desc = "Termine la routine (avec une valeur éventuelle).", params = {"valeur"}}
  t.RAISE = {fam = "DIVERS", lib = "RAISE", ico = "⚠", desc = "Lève une erreur.", params = {"message"}}
  t.SQL = {fam = "DIVERS", lib = "SQL", ico = "⌘", desc = "Instruction conservée telle quelle.", params = {}}
  bloc_types_cache = t
retourner t

fonction BLOC_TYPE(g)
  locale t = BLOC_TYPES()[majuscule(sisinon(g = nul, "SQL", g))]
retourner sisinon(t = nul, BLOC_TYPES().SQL, t)

fonction FAMILLE(cle)
  pour chaque f dans FAMILLES()
    si f.cle = cle
      retourner f
    finsi
  suivant
retourner FAMILLES()[8]

fonction COULEUR_BLOC(g)
retourner FAMILLE(BLOC_TYPE(g).fam).coul

fonction COULEUR_NATURE(n)
  n = majuscule(sisinon(n = nul, "", n))
  faire cas
  cas n = "SELECT" ou n = "LECTURE"
    retourner "#60A5FA"
  cas n = "INSERT" ou n = "UPDATE" ou n = "DELETE" ou n = "MERGE" ou n = "ECRITURE"
    retourner "#F87171"
  cas n = "EXEC" ou n = "APPEL"
    retourner "#A78BFA"
  cas n = "DECLENCHEUR"
    retourner "#F472B6"
  cas n = "FK"
    retourner "#94A3B8"
  cas n = "ES"
    retourner "#FACC15"
  fincas
retourner "#94A3B8"

fonction LIBELLE_NATURE(n)
  locale t = {SELECT = "lit", INSERT = "insère dans", UPDATE = "met à jour", DELETE = "supprime dans", MERGE = "fusionne dans", ;
              EXEC = "appelle", APPEL = "utilise la fonction", DECLENCHEUR = "déclenche", FK = "référence", ES = "échange avec"}
  locale l = t[majuscule(sisinon(n = nul, "", n))]
retourner sisinon(l = nul, "dépend de", l)

fonction COULEURS_MODULES()
retourner {"#38BDF8", "#A78BFA", "#34D399", "#FBBF24", "#F472B6", "#60A5FA", "#F87171", "#2DD4BF", "#C084FC", "#FB923C"}
