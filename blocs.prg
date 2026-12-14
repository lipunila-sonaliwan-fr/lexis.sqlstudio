&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : moteur de blocs — SQL -> graphe de blocs -> SQL, multi-dialecte.
&&
&&   texte SQL --BL_ANALYSER(texte, dialecte)--> modèle --BL_GENERER(M, dialecte)--> texte SQL
&&
&& Dialectes : tsql (SQL Server), psql (Firebird), pgsql (DuckDB, PostgreSQL : PL/pgSQL),
&& studio (pseudo-instructions d'E/S des nœuds API, ETL, fichiers et connecteurs).
&&
&& Modèle : {entete = {texte, genre, nom, params, retour} ou nul, corps = {nœuds}, dialecte,
&&           commentaire = {lignes}}
&& Nœud    : {genre, props = {…}, sql (instruction simple), comm = {lignes}, l1, l2,
&&            et pour les nœuds composés : alors, sinon (IF) · branches {{condition, corps}},
&&            sinon (CASE) · corps (WHILE, FOR, FOREACH, CURSOR) · essai, capture (TRY)}
&& Le découpage lexical est confié à DuckDB (une expression régulière) : rapide et sûr.

&&
&& Découpage lexical
&&

fonction BL_REGEX()
retourner "(--[^\n]*|/\*(?s:.*?)\*/|N?'(?:[^']|'')*'|\[[^\]]*\]|" + car(34) + "(?:[^" + car(34) + "]|" + car(34) + car(34) + ")*" + car(34) + ;
          "|@@?[\w$#]+|:[A-Za-z_][\w$]*|##?[\w$#]+|[A-Za-z_\x{00C0}-\x{024F}][\w$#\x{00C0}-\x{024F}]*|[0-9]+(?:\.[0-9]+)?(?:[eE][-+]?[0-9]+)?" + ;
          "|\n|<>|!=|>=|<=|\|\||::|:=|\+=|-=|\*=|/=|[^\s\w])"

fonction BL_SQL_JETONS(source)
  locale re = remplacertexte(BL_REGEX(), "'", "''")
retourner "with t as (select " + source + "), " + ;
  "a as (select oid, regexp_extract_all(txt, '" + re + "') l from t), " + ;
  "u as (select oid, unnest(l) as tok, generate_subscripts(l, 1) as ord from a), " + ;
  "v as (select oid, ord, tok, 1 + coalesce(sum(length(tok) - length(replace(tok, chr(10), ''))) " + ;
  "over (partition by oid order by ord rows between unbounded preceding and 1 preceding), 0) as ligne from u) " + ;
  "select oid, ligne as l, tok as o, upper(tok) as u, " + ;
  "case when starts_with(tok, '--') or starts_with(tok, '/*') then 'C' " + ;
  "when tok like 'N''%' or tok like '''%' then 'S' when tok like '[%' or tok like '" + car(34) + "%' then 'I' " + ;
  "when tok like '@%' or (tok like ':%' and length(tok) > 1 and tok <> '::' and tok <> ':=') then 'V' " + ;
  "when tok like '#%' and length(tok) > 1 then 'T' when regexp_matches(tok, '^[0-9]') then 'N' " + ;
  "when regexp_matches(tok, '^[A-Za-z_\x{00C0}-\x{024F}]') then 'W' else 'P' end as k " + ;
  "from v where tok <> chr(10) order by oid, ord"

fonction BL_JETONS(texte_)
  si texte_ = nul ou rogner(chaine(texte_)) = ""
    retourner {}
  finsi
retourner requete(BL_SQL_JETONS("0 as oid, ?::varchar as txt"), chaine(texte_))

fonction BL_JETONS_NOEUDS(ids)
  && jetons de plusieurs nœuds en une requête : table "id" -> liste de jetons
  locale par = {}
  si #ids = 0
    retourner par
  finsi
  locale r = requete(BL_SQL_JETONS("id as oid, definition as txt from noeuds where list_contains(string_split(?, ',')::integer[], id) " + ;
                                  "and definition is not null"), joindre(ids, ","))
  pour chaque j dans r
    locale k = chaine(j.oid)
    si par[k] = nul
      par[k] = {}
    finsi
    inserer(par[k], j)
  suivant
retourner par

&&
&& Vocabulaire
&&

fonction BL_DEBUTS()
  && mots qui commencent une instruction (T-SQL n'impose pas le « ; »)
  globale bl_debuts_c
  si bl_debuts_c = nul
    bl_debuts_c = ENSEMBLE({"SELECT", "INSERT", "UPDATE", "DELETE", "MERGE", "EXEC", "EXECUTE", "DECLARE", "SET", "IF", "WHILE", ;
      "BEGIN", "END", "RETURN", "PRINT", "RAISERROR", "THROW", "OPEN", "FETCH", "CLOSE", "DEALLOCATE", "TRUNCATE", "CREATE", ;
      "DROP", "ALTER", "COMMIT", "ROLLBACK", "SAVE", "GOTO", "WAITFOR", "USE", "GO", "ELSE", "BREAK", "CONTINUE", "BULK", ;
      "COPY", "CALL", "FOR", "LOOP", "SUSPEND", "EXIT", "LEAVE", "EXCEPTION", "RAISE", "REST", "EMAIL", "FTP", "CSV", "JSON", "XML"})
  finsi
retourner bl_debuts_c

fonction BL_RESERVES()
  globale bl_reserves_c
  si bl_reserves_c = nul
    bl_reserves_c = ENSEMBLE({"SELECT", "FROM", "WHERE", "AND", "OR", "NOT", "IN", "IS", "NULL", "AS", "ON", "JOIN", "INNER", ;
      "LEFT", "RIGHT", "FULL", "OUTER", "CROSS", "APPLY", "GROUP", "BY", "ORDER", "HAVING", "UNION", "ALL", "DISTINCT", "TOP", ;
      "INSERT", "INTO", "VALUES", "UPDATE", "SET", "DELETE", "MERGE", "USING", "WHEN", "THEN", "ELSE", "END", "CASE", "MATCHED", ;
      "EXEC", "EXECUTE", "PROCEDURE", "PROC", "FUNCTION", "BEGIN", "IF", "WHILE", "RETURN", "DECLARE", "TABLE", "VIEW", ;
      "CREATE", "ALTER", "DROP", "EXISTS", "BETWEEN", "LIKE", "WITH", "NOLOCK", "OUTPUT", "TRY", "CATCH", "TRAN", "TRANSACTION", ;
      "COMMIT", "ROLLBACK", "CURSOR", "FOR", "OPEN", "FETCH", "NEXT", "CLOSE", "DEALLOCATE", "ASC", "DESC", "LIMIT", "OFFSET", ;
      "ROWS", "ONLY", "FIRST", "SKIP", "DO", "SUSPEND", "RETURNS", "VARIABLE", "TRIGGER", "ACTIVE", "BEFORE", "AFTER", "POSITION", ;
      "OVER", "PARTITION", "CAST", "CONVERT", "COUNT", "SUM", "MIN", "MAX", "AVG", "COALESCE", "ISNULL", "NULLIF", "LOOP", "CALL", ;
      "INTEGER", "INT", "BIGINT", "VARCHAR", "NVARCHAR", "CHAR", "DATE", "DECIMAL", "NUMERIC", "BIT", "MONEY", "FLOAT", "DOUBLE", ;
      "TIMESTAMP", "DATETIME", "DATETIME2", "BOOLEAN", "TEXT", "BLOB", "PRIMARY", "KEY", "FOREIGN", "REFERENCES", "DEFAULT", ;
      "CONSTRAINT", "INDEX", "UNIQUE", "CHECK", "TRUE", "FALSE", "RAISERROR", "THROW", "PRINT", "LANGUAGE", "REPLACE", "OR", ;
      "MACRO", "MATERIALIZED", "COPY", "TO", "FORMAT", "HEADER", "INCLUDE", "NOCOUNT", "GETDATE", "CURRENT_TIMESTAMP", "ROW_COUNT", "SQLCODE"})
  finsi
retourner bl_reserves_c

fonction BL_MOT_CLE(u)
retourner BL_RESERVES()[u] <> nul

&&
&& Texte d'une plage de jetons (espacement lisible, retours à la ligne aux clauses)
&&

fonction BL_ESPACE(a, b)
  locale bo = b.o
  si bo = "," ou bo = ";" ou bo = ")" ou bo = "." ou bo = "::"
    retourner faux
  finsi
  si a.o = "(" ou a.o = "." ou a.o = "::"
    retourner faux
  finsi
  si bo = "(" et (a.k = "W" ou a.k = "I") et (non BL_MOT_CLE(a.u) ou BL_SANS_ESPACE()[a.u] <> nul)
    retourner faux
  finsi
retourner vrai

fonction BL_SANS_ESPACE()
  && fonctions et types écrits collés à leur parenthèse : SUM(x), DECIMAL(5, 2)
  globale bl_sans_espace_c
  si bl_sans_espace_c = nul
    bl_sans_espace_c = ENSEMBLE({"COUNT", "SUM", "MIN", "MAX", "AVG", "COALESCE", "ISNULL", "NULLIF", "CAST", "CONVERT", "GETDATE", ;
      "LEFT", "RIGHT", "REPLACE", "INT", "INTEGER", "BIGINT", "VARCHAR", "NVARCHAR", "CHAR", "DECIMAL", "NUMERIC", "FLOAT", ;
      "DOUBLE", "DATE", "DATETIME", "DATETIME2", "TIMESTAMP", "MONEY", "BIT", "TEXT", "BLOB", "OVER", "ROW_COUNT"})
  finsi
retourner bl_sans_espace_c

fonction BL_TXT(toks, d, f)
  && texte sur une ligne (sans commentaires)
  locale parts = {}
  locale prec = nul
  pour i = d a f
    locale tk = toks[i]
    si tk.k <> "C"
      si prec <> nul et BL_ESPACE(prec, tk)
        inserer(parts, " ")
      finsi
      inserer(parts, tk.o)
      prec = tk
    finsi
  suivant
retourner joindre(parts, "")

fonction BL_CLAUSES_LIGNE()
  globale bl_clauses_ligne_c
  si bl_clauses_ligne_c = nul
    bl_clauses_ligne_c = ENSEMBLE({"FROM", "WHERE", "GROUP", "ORDER", "HAVING", "VALUES", "UNION", "EXCEPT", "INTERSECT", ;
                                 "INNER", "LEFT", "RIGHT", "FULL", "CROSS", "JOIN", "USING", "WHEN", "OUTPUT", "RETURNING", "INTO", "SET", "LIMIT"})
  finsi
retourner bl_clauses_ligne_c

fonction BL_TXT_FORMATE(toks, d, f)
  && texte multiligne : une clause par ligne au niveau 0 des parenthèses
  locale lignes_ = {}
  locale cour = {}
  locale prec = nul
  locale prof = 0
  locale cl = BL_CLAUSES_LIGNE()
  locale premier = vrai
  locale cas_ = 0
  pour i = d a f
    locale tk = toks[i]
    si tk.k <> "C"
      locale coupe = faux
      si tk.k = "W" et tk.u = "CASE"
        cas_ += 1
      sinonsi tk.k = "W" et tk.u = "END" et cas_ > 0
        cas_ -= 1
      finsi
      si prof = 0 et cas_ = 0 et non premier et tk.k = "W" et cl[tk.u] <> nul
        && JOIN après LEFT/INNER… et BY après GROUP/ORDER restent sur la même ligne
        locale pu = sisinon(prec = nul, "", prec.u)
        si non (tk.u = "JOIN" et (pu = "LEFT" ou pu = "RIGHT" ou pu = "INNER" ou pu = "FULL" ou pu = "CROSS" ou pu = "OUTER"))
          si non (tk.u = "INTO" et (pu = "INSERT" ou pu = "MERGE" ou pu = "INSERT"))
            si non (tk.u = "SET" et pu = "UPDATE")
              coupe = vrai
            finsi
          finsi
        finsi
        si (tk.u = "INTO" ou tk.u = "SET") et i > d
          && INTO de SELECT … INTO, SET d'UPDATE : à la ligne ; ailleurs (UPDATE OR INSERT INTO) non
          si pu = "OR" ou pu = "INSERT" ou pu = "MERGE" ou pu = "UPDATE"
            coupe = faux
          finsi
        finsi
      finsi
      si coupe et #cour > 0
        inserer(lignes_, joindre(cour, ""))
        cour = {}
        prec = nul
      finsi
      si prec <> nul et BL_ESPACE(prec, tk)
        inserer(cour, " ")
      finsi
      inserer(cour, tk.o)
      si tk.o = "("
        prof += 1
      sinonsi tk.o = ")"
        prof = max(0, prof - 1)
      finsi
      prec = tk
      premier = faux
    finsi
  suivant
  si #cour > 0
    inserer(lignes_, joindre(cour, ""))
  finsi
  && les lignes suivantes sont indentées sous la première
  pour k = 2 a #lignes_
    lignes_[k] = "    " + lignes_[k]
  suivant
retourner joindre(lignes_, car(10))

&&
&& Fin d'une instruction simple
&&

fonction BL_FIN(P, d)
  && index du dernier jeton de l'instruction qui commence en d (le « ; » éventuel est inclus)
  locale toks = P.t
  locale prof = 0
  locale cas_ = 0
  locale fk = toks[d].u
  locale vu_source = faux
  locale vu_set = faux
  locale vu_principal = faux
  locale i = d + 1
  locale tsql = P.d = "tsql"
  tantque i <= P.n
    locale tk = toks[i]
    locale u = tk.u
    si tk.k = "P"
      si u = "("
        prof += 1
      sinonsi u = ")"
        prof -= 1
        si prof < 0
          retourner i - 1
        finsi
      sinonsi u = ";" et prof = 0
        retourner i
      finsi
    sinonsi tk.k = "W" et prof = 0
      locale pu = toks[i - 1].u
      si u = "CASE"
        cas_ += 1
      sinonsi u = "END" et cas_ > 0
        cas_ -= 1
      sinonsi pu = "."
        && partie d'un nom
      sinonsi u = "END"
        retourner i - 1
      sinonsi tsql et cas_ = 0 et BL_DEBUTS()[u] <> nul
        locale continue_ = faux
        si fk = "WITH" et non vu_principal et (u = "SELECT" ou u = "INSERT" ou u = "UPDATE" ou u = "DELETE" ou u = "MERGE")
          continue_ = vrai
          vu_principal = vrai
        sinonsi fk = "INSERT" et non vu_source et (u = "SELECT" ou u = "EXEC" ou u = "EXECUTE")
          continue_ = vrai
          vu_source = vrai
        sinonsi u = "SELECT" et (pu = "UNION" ou pu = "ALL" ou pu = "EXCEPT" ou pu = "INTERSECT" ou pu = "FOR")
          continue_ = vrai
        sinonsi fk = "UPDATE" et u = "SET" et non vu_set
          continue_ = vrai
          vu_set = vrai
        sinonsi fk = "MERGE" et (u = "UPDATE" ou u = "DELETE" ou u = "INSERT") et (pu = "THEN")
          continue_ = vrai
        sinonsi fk = "MERGE" et u = "SET" et pu = "UPDATE"
          continue_ = vrai
        sinonsi u = "FOR" et (fk = "SELECT" ou fk = "DECLARE")
          && FOR XML / FOR JSON / DECLARE … CURSOR FOR
          continue_ = vrai
        sinonsi (u = "SET" ou u = "SELECT" ou u = "UPDATE" ou u = "DELETE" ou u = "INSERT") et (pu = "OR" ou pu = "THEN")
          continue_ = vrai
        sinonsi fk = "CREATE" ou fk = "ALTER"
          && CREATE TABLE … AS SELECT, CREATE VIEW … AS SELECT
          continue_ = (u = "SELECT" ou u = "WITH") et (pu = "AS" ou pu = ")")
        finsi
        si non continue_
          retourner i - 1
        finsi
      sinonsi u = "VALUES" et fk = "INSERT"
        vu_source = vrai
      finsi
    finsi
    i += 1
  fintantque
retourner P.n

&&
&& Analyse : texte -> modèle
&&

fonction BL_ANALYSER(texte_, dialecte_)
  locale toks = BL_JETONS(texte_)
retourner BL_ANALYSER_JETONS(toks, dialecte_)

fonction BL_ANALYSER_JETONS(toks, dialecte_)
  locale P = {t = toks, i = 1, n = #toks, d = sisinon(dialecte_ = nul, "tsql", dialecte_), comm = {}, curseurs = {}, erreurs = {}}
  locale M = {entete = nul, corps = {}, dialecte = P.d, commentaire = {}, decl = {}}
  && commentaires de tête
  tantque P.i <= P.n et toks[P.i].k = "C"
    inserer(M.commentaire, BL_COMMENTAIRE(toks[P.i].o))
    P.i += 1
  fintantque
  si P.i <= P.n
    locale u = toks[P.i].u
    si u = "CREATE" ou u = "ALTER" ou u = "RECREATE"
      M.entete = BL_ENTETE(P)
    finsi
  finsi
  essayer
    M.corps = BL_LISTE(P, nul)
  capturer e
    inserer(P.erreurs, chaine(e))
    && le reste du texte est conservé tel quel
    si P.i <= P.n
      inserer(M.corps, {genre = "SQL", props = {}, sql = BL_TXT_FORMATE(toks, P.i, P.n), comm = {}, l1 = toks[P.i].l, l2 = toks[P.n].l})
    finsi
  finessayer
  && T-SQL : un BEGIN … END englobant le corps est retiré (il est régénéré)
  M.erreurs = P.erreurs
  BL_NUMEROTER(M)
  M.vars = BL_VARIABLES(M)
retourner M

fonction BL_VARIABLES(M)
  && noms des variables et paramètres (sans @ ni :), pour convertir d'un dialecte à l'autre
  locale v = {}
  si M.entete <> nul
    pour chaque p dans sisinon(M.entete.params = nul, {}, M.entete.params)
      v[majuscule(remplacertexte(remplacertexte(p.nom, "@", ""), ":", ""))] = vrai
    suivant
    pour chaque p dans sisinon(M.entete.sorties = nul, {}, M.entete.sorties)
      v[majuscule(remplacertexte(remplacertexte(p.nom, "@", ""), ":", ""))] = vrai
    suivant
  finsi
  pour chaque k, e dans M.index
    locale nd = e.noeud
    si nd.genre = "DECLARE" et nd.props.variables <> nul et nd.props.curseur = nul
      pour chaque morceau dans BL_MORCEAUX(nd.props.variables)
        locale nomv = rogner(morceau)
        locale p1 = position(" ", nomv)
        si p1 > 0
          nomv = gauche(nomv, p1 - 1)
        finsi
        si nomv <> ""
          v[majuscule(remplacertexte(remplacertexte(nomv, "@", ""), ":", ""))] = vrai
        finsi
      suivant
    sinonsi nd.genre = "FOR" et nd.props.variable <> nul
      v[majuscule(remplacertexte(nd.props.variable, "@", ""))] = vrai
    finsi
  suivant
retourner v

fonction BL_MORCEAUX(t)
  && découpe aux virgules de niveau 0
  locale r = {}
  locale cour = ""
  locale prof = 0
  pour chaque c dans caracteres(sisinon(t = nul, "", t))
    si c = "("
      prof += 1
    sinonsi c = ")"
      prof -= 1
    finsi
    si c = "," et prof = 0
      inserer(r, cour)
      cour = ""
    sinon
      cour = cour + c
    finsi
  suivant
  si rogner(cour) <> ""
    inserer(r, cour)
  finsi
retourner r

fonction BL_COMMENTAIRE(o)
  locale s = chaine(o)
  si commencepar(s, "--")
    retourner rogner(souschaine(s, 3))
  finsi
  s = remplacertexte(remplacertexte(s, "/*", ""), "*/", "")
retourner rogner(s)

fonction BL_ENTETE(P)
  && CREATE [OR ALTER | OR REPLACE] genre nom (…) … AS
  locale toks = P.t
  locale d = P.i
  locale e = {genre = "", nom = "", params = {}, retour = "", texte = "", cible = "", vue = faux}
  locale i = d + 1
  tantque i <= P.n et (toks[i].u = "OR" ou toks[i].u = "ALTER" ou toks[i].u = "REPLACE" ou toks[i].u = "TEMP" ou toks[i].u = "TEMPORARY")
    i += 1
  fintantque
  si i > P.n
    retourner nul
  finsi
  locale g = toks[i].u
  si g = "MATERIALIZED"
    i += 1
    g = "VUE_MAT"
  finsi
  faire cas
  cas g = "PROCEDURE" ou g = "PROC"
    e.genre = "PROCEDURE"
  cas g = "FUNCTION" ou g = "MACRO"
    e.genre = "FONCTION"
    si g = "MACRO"
      && macro DuckDB : une expression ou une requête, sans corps procédural
      e.vue = vrai
      e.macro = vrai
    finsi
  cas g = "TRIGGER"
    e.genre = "DECLENCHEUR"
  cas g = "VIEW" ou g = "VUE_MAT"
    e.genre = sisinon(g = "VUE_MAT", "VUE_MAT", "VUE")
    e.vue = vrai
  cas g = "TABLE"
    e.genre = "TABLE"
    e.vue = vrai
  cas g = "PACKAGE"
    e.genre = "PAQUETAGE"
  autrement
    retourner nul
  fincas
  i += 1
  && nom (éventuellement qualifié)
  locale dn = i
  tantque i + 1 <= P.n et toks[i + 1].o = "."
    i += 2
  fintantque
  e.nom = DERNIERE_PARTIE(BL_TXT(toks, dn, i))
  e.nomcomplet = BL_TXT(toks, dn, i)
  i += 1
  && paramètres entre parenthèses juste après le nom
  locale dp = 0
  locale fp = 0
  si i <= P.n et toks[i].o = "("
    dp = i
    locale pr0 = 0
    locale j = i
    tantque j <= P.n
      si toks[j].o = "("
        pr0 += 1
      sinonsi toks[j].o = ")"
        pr0 -= 1
        si pr0 = 0
          sortir
        finsi
      finsi
      j += 1
    fintantque
    fp = j
  finsi
  && jusqu'au AS (niveau 0) ; « EXECUTE AS » n'est pas la fin de l'en-tête
  locale prof = 0
  locale fin_ = 0
  tantque i <= P.n
    locale tk = toks[i]
    si tk.o = "("
      prof += 1
    sinonsi tk.o = ")"
      prof -= 1
    sinonsi prof = 0 et tk.k = "W" et tk.u = "AS" et toks[i - 1].u <> "EXECUTE" et toks[i - 1].u <> "EXEC"
      fin_ = i
      sortir
    sinonsi prof = 0 et tk.k = "W" et (tk.u = "RETURNS" ou tk.u = "RETURN")
      e.retour = "?"
    sinonsi prof = 0 et tk.k = "W" et (tk.u = "ON" ou tk.u = "FOR") et e.genre = "DECLENCHEUR" et e.cible = ""
      si i + 1 <= P.n
        e.cible = DERNIERE_PARTIE(toks[i + 1].o)
      finsi
    sinonsi prof = 0 et tk.u = "BEGIN" et P.d = "pgsql"
      fin_ = i - 1
      sortir
    finsi
    i += 1
  fintantque
  si fin_ = 0
    fin_ = P.n
  finsi
  si (e.genre = "PROCEDURE" ou e.genre = "FONCTION") et dp > 0 et fp > dp + 1
    e.params = BL_PARAMS(toks, dp + 1, fp - 1)
  sinonsi e.genre = "PROCEDURE" et P.d = "tsql" et dp = 0
    && T-SQL : paramètres sans parenthèses (CREATE PROCEDURE p @a INT, @b INT AS)
    locale j2 = dn
    tantque j2 <= fin_ et toks[j2].k <> "V"
      j2 += 1
    fintantque
    si j2 < fin_
      e.params = BL_PARAMS(toks, j2, fin_ - 1)
    finsi
  finsi
  && RETURNS … ; RETURNS (a INT, b INT) : paramètres de sortie (PSQL)
  e.sorties = {}
  pour j = dn a fin_
    si toks[j].u = "RETURNS" et e.retour = "?"
      e.retour = BL_TXT(toks, j + 1, fin_ - 1)
      si j + 1 < fin_ et toks[j + 1].o = "(" et e.genre = "PROCEDURE"
        locale pr1 = 0
        locale k1 = j + 1
        tantque k1 < fin_
          si toks[k1].o = "("
            pr1 += 1
          sinonsi toks[k1].o = ")"
            pr1 -= 1
            si pr1 = 0
              sortir
            finsi
          finsi
          k1 += 1
        fintantque
        e.sorties = BL_PARAMS(toks, j + 2, k1 - 1)
        pour chaque ps dans e.sorties
          ps.sortie = vrai
        suivant
        e.retour = ""
      finsi
    finsi
  suivant
  e.texte = BL_TXT(toks, d, fin_)
  e.l1 = toks[d].l
  e.l2 = toks[fin_].l
  P.i = fin_ + 1
  && PL/pgSQL : AS $$ … $$ : le contenu est relu comme corps (rare dans DuckDB)
  si P.i <= P.n et toks[P.i].o = "$"
    tantque P.i <= P.n et toks[P.i].o = "$"
      P.i += 1
    fintantque
  finsi
retourner e

fonction BL_PARAMS(toks, d, f)
  && « @a INT = 0 OUTPUT, @b VARCHAR(10) » -> {{nom, type, defaut, sortie}}
  locale r = {}
  locale prof = 0
  locale debut_ = d
  pour i = d a f + 1
    locale fin_morceau = i > f
    si non fin_morceau
      si toks[i].o = "("
        prof += 1
      sinonsi toks[i].o = ")"
        prof -= 1
      sinonsi toks[i].o = "," et prof = 0
        fin_morceau = vrai
      finsi
    finsi
    si fin_morceau et i > debut_
      locale p = {nom = toks[debut_].o, type = "", defaut = "", sortie = faux}
      locale k = debut_ + 1
      tantque k < i et toks[k].u = "AS"
        k += 1
      fintantque
      locale dt = k
      tantque k < i et toks[k].o <> "=" et toks[k].u <> "OUTPUT" et toks[k].u <> "OUT" et toks[k].u <> "DEFAULT"
        k += 1
      fintantque
      p.type = BL_TXT(toks, dt, k - 1)
      pour j = k a i - 1
        si toks[j].u = "OUTPUT" ou toks[j].u = "OUT"
          p.sortie = vrai
        finsi
      suivant
      si k < i et (toks[k].o = "=" ou toks[k].u = "DEFAULT")
        locale kf = k + 1
        tantque kf < i et toks[kf].u <> "OUTPUT" et toks[kf].u <> "OUT"
          kf += 1
        fintantque
        p.defaut = BL_TXT(toks, k + 1, kf - 1)
      finsi
      inserer(r, p)
      debut_ = i + 1
    sinonsi fin_morceau
      debut_ = i + 1
    finsi
  suivant
retourner r

fonction BL_FIN_LISTE(P, arrets)
  && la liste s'arrête sur END (et WHEN pour les gestionnaires PSQL) ou sur un mot d'arrêt ;
  && les commentaires qui précèdent sont gardés pour l'instruction suivante
  tantque P.i <= P.n et P.t[P.i].k = "C"
    inserer(P.comm, BL_COMMENTAIRE(P.t[P.i].o))
    P.i += 1
  fintantque
  si P.i > P.n
    retourner vrai
  finsi
  locale tk = P.t[P.i]
  si tk.k <> "W"
    retourner faux
  finsi
  si arrets <> nul et arrets[tk.u] <> nul
    retourner vrai
  finsi
retourner faux

fonction BL_LISTE(P, arrets)
  locale r = {}
  tantque non BL_FIN_LISTE(P, arrets)
    locale avant = P.i
    locale nd = BL_LIRE(P)
    si nd <> nul
      si nd.genre = "BLOC"
        pour chaque x dans nd.corps
          inserer(r, x)
        suivant
      sinon
        inserer(r, nd)
      finsi
    finsi
    si P.i = avant
      && sécurité : jamais de boucle sans progrès
      P.i += 1
    finsi
  fintantque
retourner r

fonction BL_ARRETS(liste)
retourner ENSEMBLE(liste)

procedure BL_ATTENDRE(P, mot)
  && consomme le mot attendu s'il est là
  si P.i <= P.n et P.t[P.i].u = mot
    P.i += 1
  finsi
retourner

procedure BL_PV(P)
  tantque P.i <= P.n et P.t[P.i].o = ";"
    P.i += 1
  fintantque
retourner

fonction BL_UN(P)
  && une instruction (un bloc BEGIN … END compte pour une) -> liste de nœuds
  locale nd = BL_LIRE(P)
  si nd = nul
    retourner {}
  finsi
  si nd.genre = "BLOC"
    retourner nd.corps
  finsi
retourner {nd}

fonction BL_NOEUD(genre_, P, d, f)
  locale toks = P.t
  locale nd = {genre = genre_, props = {}, sql = "", comm = P.comm, l1 = toks[d].l, l2 = toks[max(d, f)].l}
  P.comm = {}
retourner nd

fonction BL_CONDITION(P)
  && condition d'un IF / WHILE : jusqu'à THEN / DO / LOOP ou au début de l'instruction (T-SQL)
  locale toks = P.t
  locale d = P.i
  locale prof = 0
  locale i = d
  tantque i <= P.n
    locale tk = toks[i]
    si tk.o = "("
      prof += 1
    sinonsi tk.o = ")"
      prof -= 1
    sinonsi prof = 0 et tk.k = "W"
      si tk.u = "THEN" ou tk.u = "DO" ou tk.u = "LOOP"
        sortir
      finsi
      si i > d et BL_DEBUTS()[tk.u] <> nul et toks[i - 1].o <> "." et tk.u <> "SELECT" et tk.u <> "EXISTS"
        sortir
      finsi
      si i > d et tk.u = "SELECT" et prof = 0 et toks[i - 1].o <> "("
        sortir
      finsi
    finsi
    i += 1
  fintantque
  locale c = BL_TXT(toks, d, i - 1)
  P.i = i
  locale fin_mot = ""
  si P.i <= P.n
    fin_mot = toks[P.i].u
  finsi
  si fin_mot = "THEN" ou fin_mot = "DO"
    P.i += 1
  finsi
  && parenthèses englobantes (PSQL) retirées pour l'affichage
retourner {texte = BL_SANS_PARENTHESES(c), mot = fin_mot}

fonction BL_SANS_PARENTHESES(c)
  c = rogner(c)
  si commencepar(c, "(") et finitpar(c, ")")
    && seulement si la première parenthèse ferme à la fin
    locale prof = 0
    locale lc = caracteres(c)
    pour k = 1 a #lc
      si lc[k] = "("
        prof += 1
      sinonsi lc[k] = ")"
        prof -= 1
        si prof = 0 et k < #lc
          retourner c
        finsi
      finsi
    suivant
    retourner rogner(souschaine(c, 2, #c - 2))
  finsi
retourner c

fonction BL_LIRE(P)
  && lit une instruction à partir de P.i -> nœud (ou nul)
  locale toks = P.t
  tantque P.i <= P.n et (toks[P.i].k = "C" ou toks[P.i].o = ";")
    si toks[P.i].k = "C"
      inserer(P.comm, BL_COMMENTAIRE(toks[P.i].o))
    finsi
    P.i += 1
  fintantque
  si P.i > P.n
    retourner nul
  finsi
  locale tk = toks[P.i]
  locale u = tk.u
  locale u2 = sisinon(P.i + 1 <= P.n, toks[P.i + 1].u, "")
  locale d = P.i
  locale nd = nul
  si tk.k <> "W"
    retourner BL_SIMPLE(P)
  finsi
  faire cas
  cas u = "GO"
    P.i += 1
    retourner nul
  cas u = "BEGIN" et (u2 = "TRY")
    nd = BL_NOEUD("TRY", P, d, d)
    P.i += 2
    nd.essai = BL_LISTE(P, BL_ARRETS({"END"}))
    BL_ATTENDRE(P, "END")
    BL_ATTENDRE(P, "TRY")
    BL_PV(P)
    nd.capture = {}
    si P.i + 1 <= P.n et toks[P.i].u = "BEGIN" et toks[P.i + 1].u = "CATCH"
      P.i += 2
      nd.capture = BL_LISTE(P, BL_ARRETS({"END"}))
      BL_ATTENDRE(P, "END")
      BL_ATTENDRE(P, "CATCH")
    finsi
    nd.l2 = toks[min(P.n, max(d, P.i - 1))].l
    retourner nd
  cas u = "BEGIN" et (u2 = "TRAN" ou u2 = "TRANSACTION" ou u2 = "DISTRIBUTED" ou u2 = ";" ou (u2 = "" ))
    retourner BL_SIMPLE(P)
  cas u = "BEGIN"
    && bloc : BEGIN … [WHEN … DO … (PSQL) | EXCEPTION WHEN … (PL/pgSQL)] END
    P.i += 1
    && gestionnaires d'erreurs : WHEN … DO (PSQL) ; EXCEPTION WHEN … THEN (PL/pgSQL).
    && En PSQL, EXCEPTION en tête d'instruction lève une erreur : ce n'est pas un arrêt.
    locale arr_bloc = sisinon(P.d = "pgsql", BL_ARRETS({"END", "EXCEPTION"}), sisinon(P.d = "psql", BL_ARRETS({"END", "WHEN"}), BL_ARRETS({"END"})))
    locale corps_ = BL_LISTE(P, arr_bloc)
    locale capt = nil_liste()
    locale a_capture = faux
    tantque P.i <= P.n et ((toks[P.i].u = "WHEN" et P.d <> "tsql") ou (toks[P.i].u = "EXCEPTION" et P.d = "pgsql"))
      a_capture = vrai
      si toks[P.i].u = "EXCEPTION"
        P.i += 1
      finsi
      && WHEN ANY | SQLCODE … | EXCEPTION x DO instr  (PSQL) ; WHEN OTHERS THEN … (PL/pgSQL)
      tantque P.i <= P.n et toks[P.i].u <> "DO" et toks[P.i].u <> "THEN"
        P.i += 1
      fintantque
      P.i += 1
      si P.i > P.n
        sortir
      finsi
      si P.d = "pgsql"
        pour chaque x dans BL_LISTE(P, BL_ARRETS({"END", "WHEN"}))
          inserer(capt, x)
        suivant
      sinon
        pour chaque x dans BL_UN(P)
          inserer(capt, x)
        suivant
        BL_PV(P)
      finsi
    fintantque
    BL_ATTENDRE(P, "END")
    si a_capture
      nd = BL_NOEUD("TRY", P, d, P.i - 1)
      nd.essai = corps_
      nd.capture = capt
      retourner nd
    finsi
    retourner {genre = "BLOC", corps = corps_}
  cas u = "IF"
    retourner BL_SI(P)
  cas u = "WHILE"
    nd = BL_NOEUD("WHILE", P, d, d)
    P.i += 1
    locale c = BL_CONDITION(P)
    nd.props.condition = c.texte
    si c.mot = "LOOP" ou (P.i <= P.n et toks[P.i].u = "LOOP")
      BL_ATTENDRE(P, "LOOP")
      nd.corps = BL_LISTE(P, BL_ARRETS({"END"}))
      BL_ATTENDRE(P, "END")
      BL_ATTENDRE(P, "LOOP")
    sinon
      nd.corps = BL_UN(P)
    finsi
    si contient(majuscule(c.texte), "@@FETCH_STATUS")
      nd.genre = "CURSOR"
      nd.props.curseur = sisinon(P.dernier_curseur = nul, "", P.dernier_curseur)
      nd.props.requete = sisinon(P.curseurs[majuscule(nd.props.curseur)] = nul, "", P.curseurs[majuscule(nd.props.curseur)])
    finsi
    nd.l2 = toks[min(P.n, max(d, P.i - 1))].l
    retourner nd
  cas u = "LOOP"
    nd = BL_NOEUD("WHILE", P, d, d)
    nd.props.condition = "TRUE"
    P.i += 1
    nd.corps = BL_LISTE(P, BL_ARRETS({"END"}))
    BL_ATTENDRE(P, "END")
    BL_ATTENDRE(P, "LOOP")
    retourner nd
  cas u = "FOR" et (u2 = "SELECT" ou u2 = "EXECUTE" ou u2 = "WITH")
    && PSQL : FOR SELECT … INTO :a DO instr  /  FOR EXECUTE STATEMENT … DO
    nd = BL_NOEUD("FOREACH", P, d, d)
    P.i += 1
    locale dq = P.i
    tantque P.i <= P.n et toks[P.i].u <> "DO"
      P.i += 1
    fintantque
    nd.props.requete = BL_TXT_FORMATE(toks, dq, P.i - 1)
    nd.props.variables = BL_INTO(toks, dq, P.i - 1)
    BL_ATTENDRE(P, "DO")
    nd.corps = BL_UN(P)
    retourner nd
  cas u = "FOR"
    && PL/pgSQL : FOR v IN a..b LOOP … END LOOP / FOR r IN SELECT … LOOP
    nd = BL_NOEUD("FOR", P, d, d)
    P.i += 1
    locale dv = P.i
    tantque P.i <= P.n et toks[P.i].u <> "LOOP"
      P.i += 1
    fintantque
    locale tete = BL_TXT(toks, dv, P.i - 1)
    locale pin = position(" IN ", majuscule(tete))
    si pin > 0
      nd.props.variable = rogner(gauche(tete, pin - 1))
      locale reste = rogner(souschaine(tete, pin + 4))
      locale pp = position("..", reste)
      si pp > 0
        nd.props.debut = rogner(gauche(reste, pp - 1))
        nd.props.fin = rogner(souschaine(reste, pp + 2))
      sinon
        nd.genre = "FOREACH"
        nd.props.requete = reste
        nd.props.variables = nd.props.variable
      finsi
    sinon
      nd.props.variable = tete
    finsi
    BL_ATTENDRE(P, "LOOP")
    nd.corps = BL_LISTE(P, BL_ARRETS({"END"}))
    BL_ATTENDRE(P, "END")
    BL_ATTENDRE(P, "LOOP")
    retourner nd
  cas u = "CASE" et P.d = "pgsql"
    && instruction CASE (PL/pgSQL) : CASE WHEN c THEN … [ELSE …] END CASE
    nd = BL_NOEUD("CASE", P, d, d)
    nd.branches = {}
    nd.sinon = {}
    P.i += 1
    tantque P.i <= P.n et toks[P.i].u = "WHEN"
      P.i += 1
      locale cc = BL_CONDITION(P)
      inserer(nd.branches, {condition = cc.texte, corps = BL_LISTE(P, BL_ARRETS({"WHEN", "ELSE", "END"}))})
    fintantque
    si P.i <= P.n et toks[P.i].u = "ELSE"
      P.i += 1
      nd.sinon = BL_LISTE(P, BL_ARRETS({"END"}))
    finsi
    BL_ATTENDRE(P, "END")
    BL_ATTENDRE(P, "CASE")
    retourner nd
  fincas
retourner BL_SIMPLE(P)

fonction nil_liste()
retourner {}

fonction BL_SI(P)
  locale toks = P.t
  locale d = P.i
  locale nd = BL_NOEUD("IF", P, d, d)
  P.i += 1
  locale c = BL_CONDITION(P)
  nd.props.condition = c.texte
  nd.sinon = {}
  si c.mot = "THEN" et P.d = "pgsql"
    && IF … THEN … ELSIF … ELSE … END IF
    nd.alors = BL_LISTE(P, BL_ARRETS({"ELSIF", "ELSEIF", "ELSE", "END"}))
    si P.i <= P.n et (toks[P.i].u = "ELSIF" ou toks[P.i].u = "ELSEIF")
      && la suite ELSIF devient un IF imbriqué dans le SINON
      toks[P.i].u = "IF"
      nd.sinon = {BL_SI_PG(P)}
      retourner BL_CHAINE_CASE(nd)
    finsi
    si P.i <= P.n et toks[P.i].u = "ELSE"
      P.i += 1
      nd.sinon = BL_LISTE(P, BL_ARRETS({"END"}))
    finsi
    BL_ATTENDRE(P, "END")
    BL_ATTENDRE(P, "IF")
    retourner BL_CHAINE_CASE(nd)
  finsi
  nd.alors = BL_UN(P)
  BL_PV(P)
  && commentaires entre le bloc et ELSE
  locale j = P.i
  tantque j <= P.n et toks[j].k = "C"
    j += 1
  fintantque
  si j <= P.n et toks[j].u = "ELSE"
    P.i = j + 1
    nd.sinon = BL_UN(P)
  finsi
  nd.l2 = toks[min(P.n, max(d, P.i - 1))].l
retourner BL_CHAINE_CASE(nd)

fonction BL_SI_PG(P)
  && ELSIF (déjà renommé IF) … jusqu'au END IF commun
  locale toks = P.t
  locale d = P.i
  locale nd = BL_NOEUD("IF", P, d, d)
  P.i += 1
  locale c = BL_CONDITION(P)
  nd.props.condition = c.texte
  nd.sinon = {}
  nd.alors = BL_LISTE(P, BL_ARRETS({"ELSIF", "ELSEIF", "ELSE", "END"}))
  si P.i <= P.n et (toks[P.i].u = "ELSIF" ou toks[P.i].u = "ELSEIF")
    toks[P.i].u = "IF"
    nd.sinon = {BL_SI_PG(P)}
    retourner nd
  finsi
  si P.i <= P.n et toks[P.i].u = "ELSE"
    P.i += 1
    nd.sinon = BL_LISTE(P, BL_ARRETS({"END"}))
  finsi
  BL_ATTENDRE(P, "END")
  BL_ATTENDRE(P, "IF")
retourner nd

fonction BL_CHAINE_CASE(nd)
  && IF / ELSE IF / ELSE IF … (3 conditions ou plus) -> bloc CASE (régénéré en IF / ELSE IF)
  locale branches_ = {}
  locale x = nd
  tantque x <> nul
    inserer(branches_, {condition = x.props.condition, corps = x.alors})
    si #x.sinon = 1 et x.sinon[1].genre = "IF" et #x.sinon[1].comm = 0
      x = x.sinon[1]
    sinon
      sortir
    finsi
  fintantque
  si #branches_ < 3
    retourner nd
  finsi
  locale c = {genre = "CASE", props = {}, comm = nd.comm, l1 = nd.l1, l2 = nd.l2, branches = branches_, sinon = x.sinon}
retourner c

fonction BL_INTO(toks, d, f)
  && variables après INTO (PSQL : INTO :a, :b)
  pour i = d a f
    si toks[i].u = "INTO"
      retourner BL_TXT(toks, i + 1, f)
    finsi
  suivant
retourner ""

fonction BL_SIMPLE(P)
  && instruction simple : genre, paramètres, texte
  locale toks = P.t
  locale d = P.i
  locale f = BL_FIN(P, d)
  si f < d
    f = d
  finsi
  P.i = f + 1
  locale fs = f
  si toks[fs].o = ";"
    fs -= 1
  finsi
  si fs < d
    retourner nul
  finsi
  locale nd = BL_NOEUD("SQL", P, d, fs)
  nd.sql = BL_TXT_FORMATE(toks, d, fs)
  essayer
    BL_CLASSER(P, nd, d, fs)
  capturer e
    nd.genre = "SQL"
    nd.props = {}
  finessayer
retourner nd

fonction BL_CHERCHER0(toks, d, f, mot)
  && position du mot au niveau 0 des parenthèses (0 si absent)
  locale prof = 0
  pour i = d a f
    locale o = toks[i].o
    si o = "("
      prof += 1
    sinonsi o = ")"
      prof -= 1
    sinonsi prof = 0 et toks[i].u = mot et toks[i].k = "W"
      retourner i
    finsi
  suivant
retourner 0

fonction BL_SECTIONS(toks, d, f, mots)
  && découpe une instruction en clauses au niveau 0 : {mot -> {d, f}}
  && mots : liste de {cle, mot1, mot2 (facultatif)}
  locale pos = {}
  locale prof = 0
  locale cas_ = 0
  pour i = d a f
    locale tk = toks[i]
    si tk.o = "("
      prof += 1
    sinonsi tk.o = ")"
      prof -= 1
    sinonsi tk.k = "W" et prof = 0
      si tk.u = "CASE"
        cas_ += 1
      sinonsi tk.u = "END" et cas_ > 0
        cas_ -= 1
      sinonsi cas_ = 0
        pour chaque m dans mots
          si tk.u = m[2] et (#m < 3 ou (i + 1 <= f et toks[i + 1].u = m[3])) et pos[m[1]] = nul
            pos[m[1]] = {d = i + sisinon(#m < 3, 1, 2), f = f, a = i}
          finsi
        suivant
      finsi
    finsi
  suivant
  && chaque clause s'arrête avant la suivante
  locale l = {}
  pour chaque k, v dans pos
    inserer(l, {cle = k, d = v.d, a = v.a})
  suivant
  trier(l, @BL_TRI_A)
  locale r = {}
  pour k = 1 a #l
    locale fin_ = f
    si k < #l
      fin_ = l[k + 1].a - 1
    finsi
    r[l[k].cle] = {d = l[k].d, f = fin_, a = l[k].a}
  suivant
retourner r

fonction BL_TRI_A(x, y)
retourner x.a < y.a

fonction BL_SEC_TXT(toks, s, cle)
  locale x = s[majuscule(cle)]
  si x = nul ou x.f < x.d
    retourner ""
  finsi
retourner BL_TXT(toks, x.d, x.f)

fonction BL_TABLES_SOURCES(txt_from)
  && « CLIENT c JOIN COMMANDE o ON … » -> « CLIENT, COMMANDE » (affichage)
  si txt_from = nul ou txt_from = ""
    retourner ""
  finsi
  locale toks = BL_JETONS(txt_from)
  locale noms = {}
  locale attendu = vrai
  locale prof = 0
  pour i = 1 a #toks
    locale tk = toks[i]
    si tk.o = "("
      prof += 1
    sinonsi tk.o = ")"
      prof -= 1
    sinonsi prof = 0
      si attendu et (tk.k = "W" ou tk.k = "I" ou tk.k = "T" ou tk.k = "V") et non BL_MOT_CLE(tk.u)
        locale n = tk.o
        locale j = i
        tantque j + 2 <= #toks et toks[j + 1].o = "."
          n = toks[j + 2].o
          j += 2
        fintantque
        inserer(noms, DERNIERE_PARTIE(n))
        attendu = faux
      sinonsi tk.u = "JOIN" ou tk.o = "," ou tk.u = "APPLY"
        attendu = vrai
      finsi
    finsi
  suivant
retourner joindre(noms, ", ")

fonction BL_FONCTION_APPELEE(toks, d, f, P)
  && première fonction utilisateur appelée (nom qualifié, ou connu du projet) -> {nom, args} ou nul
  pour i = d a f - 1
    locale tk = toks[i]
    si (tk.k = "W" ou tk.k = "I") et toks[i + 1].o = "(" et non BL_MOT_CLE(tk.u)
      locale qualifie = i > d + 1 et toks[i - 1].o = "."
      locale connu = P.fonctions <> nul et P.fonctions[majuscule(DERNIERE_PARTIE(tk.o))] <> nul
      si qualifie ou connu
        locale nom = tk.o
        si qualifie
          nom = toks[i - 2].o + "." + tk.o
        finsi
        locale prof = 0
        locale k = i + 1
        tantque k <= f
          si toks[k].o = "("
            prof += 1
          sinonsi toks[k].o = ")"
            prof -= 1
            si prof = 0
              sortir
            finsi
          finsi
          k += 1
        fintantque
        retourner {nom = nom, args = BL_TXT(toks, i + 2, k - 1)}
      finsi
    finsi
  suivant
retourner nul

procedure BL_CLASSER(P, nd, d, f)
  locale toks = P.t
  locale u = toks[d].u
  locale u2 = sisinon(d + 1 <= f, toks[d + 1].u, "")
  locale UP = majuscule(nd.sql)
  locale pr = nd.props
  locale o2 = sisinon(d + 1 <= f, toks[min(f, d + 1)].o, "")
  locale o3 = sisinon(d + 2 <= f, toks[min(f, d + 2)].o, "")
  locale k2 = sisinon(d + 1 <= f, toks[min(f, d + 1)].k, "")
  faire cas
  cas u = "SELECT" ou u = "WITH"
    locale principal = u
    si u = "WITH"
      && WITH cte AS (…) [, …] instruction principale
      pour i = d a f
        si toks[i].k = "W" et (toks[i].u = "INSERT" ou toks[i].u = "UPDATE" ou toks[i].u = "DELETE" ou toks[i].u = "MERGE" ou toks[i].u = "SELECT") et ;
           BL_PROFONDEUR(toks, d, i) = 0
          principal = toks[i].u
          sortir
        finsi
      suivant
    finsi
    si principal <> "SELECT"
      nd.genre = principal
      pr.cible = BL_CIBLE_APRES(toks, d, f, principal)
      retourner
    finsi
    locale s = BL_SECTIONS(toks, d, f, {{"COLONNES", "SELECT"}, {"INTO", "INTO"}, {"FROM", "FROM"}, {"WHERE", "WHERE"}, ;
                                         {"GROUPBY", "GROUP", "BY"}, {"HAVING", "HAVING"}, {"ORDERBY", "ORDER", "BY"}, ;
                                         {"UNION", "UNION"}, {"FOR", "FOR"}})
    nd.genre = "SELECT"
    pr.colonnes = BL_SEC_TXT(toks, s, "COLONNES")
    pr.into = BL_SEC_TXT(toks, s, "INTO")
    pr.from = BL_SEC_TXT(toks, s, "FROM")
    pr.where = BL_SEC_TXT(toks, s, "WHERE")
    pr.groupby = BL_SEC_TXT(toks, s, "GROUPBY")
    pr.having = BL_SEC_TXT(toks, s, "HAVING")
    pr.orderby = BL_SEC_TXT(toks, s, "ORDERBY")
    si s.UNION <> nul ou u = "WITH"
      pr.complexe = vrai
    finsi
    && SELECT … FOR XML / FOR JSON : sortie XML / JSON
    si s.FOR <> nul
      locale fx = BL_SEC_TXT(toks, s, "FOR")
      si commencepar(majuscule(fx), "XML")
        nd.genre = "XML"
        pr.sens = "export"
        pr.objet = BL_TABLES_SOURCES(pr.from)
        pr.chemin = ""
        retourner
      sinonsi commencepar(majuscule(fx), "JSON")
        nd.genre = "JSON"
        pr.sens = "export"
        pr.objet = BL_TABLES_SOURCES(pr.from)
        pr.chemin = ""
        retourner
      finsi
    finsi
    && SELECT @x = dbo.f(…) / SELECT f(…) FROM RDB$DATABASE INTO :x : appel de fonction
    locale fa = BL_FONCTION_APPELEE(toks, d, f, P)
    si fa <> nul et (pr.from = "" ou contient(majuscule(pr.from), "RDB$DATABASE"))
      nd.genre = "CALL_FUNC"
      pr.fonction = fa.nom
      pr.arguments = fa.args
      locale v = pr.into
      si v = "" et d + 2 <= f et toks[d + 1].k = "V" et toks[d + 2].o = "="
        v = toks[d + 1].o
      finsi
      pr.variable = v
      retourner
    finsi
    && SELECT … FROM read_csv('…') / read_json : lecture de fichier (DuckDB)
    locale fu = majuscule(pr.from)
    si contient(fu, "READ_CSV") ou contient(fu, "READ_JSON") ou contient(fu, "OPENROWSET") ou contient(fu, "OPENJSON") ou contient(fu, "OPENXML")
      nd.genre = sisinon(contient(fu, "JSON"), "JSON", sisinon(contient(fu, "XML"), "XML", "CSV"))
      pr.sens = "import"
      pr.chemin = BL_PREMIERE_CHAINE(toks, d, f)
      pr.objet = pr.into
      si commencepar(pr.chemin, "http")
        nd.genre = "REST"
        pr.methode = "GET"
        pr.url = pr.chemin
      finsi
    finsi
  cas u = "INSERT" et (contient(UP, "ON CONFLICT") ou u2 = "OR")
    nd.genre = "UPSERT"
    BL_PARAMS_INSERT(toks, d, f, pr)
    locale pc = position("ON CONFLICT", UP)
    si pc > 0
      pr.cle = rogner(souschaine(nd.sql, pc + 11))
    finsi
  cas u = "INSERT"
    nd.genre = "INSERT"
    BL_PARAMS_INSERT(toks, d, f, pr)
  cas u = "UPDATE" et u2 = "OR"
    && Firebird : UPDATE OR INSERT INTO t (…) VALUES (…) MATCHING (…)
    nd.genre = "UPSERT"
    BL_PARAMS_INSERT(toks, d + 2, f, pr)
    locale pm = position("MATCHING", UP)
    si pm > 0
      pr.cle = rogner(souschaine(nd.sql, pm + 8))
    finsi
  cas u = "UPDATE"
    nd.genre = "UPDATE"
    locale s = BL_SECTIONS(toks, d, f, {{"CIBLE", "UPDATE"}, {"SET", "SET"}, {"FROM", "FROM"}, {"WHERE", "WHERE"}, {"OUTPUT", "OUTPUT"}})
    pr.cible = BL_SEC_TXT(toks, s, "CIBLE")
    pr.set = BL_SEC_TXT(toks, s, "SET")
    pr.from = BL_SEC_TXT(toks, s, "FROM")
    pr.where = BL_SEC_TXT(toks, s, "WHERE")
    si s.OUTPUT <> nul
      pr.complexe = vrai
    finsi
  cas u = "DELETE"
    nd.genre = "DELETE"
    locale s = BL_SECTIONS(toks, d, f, {{"CIBLE", "DELETE"}, {"WHERE", "WHERE"}, {"OUTPUT", "OUTPUT"}})
    locale c = BL_SEC_TXT(toks, s, "CIBLE")
    && DELETE FROM t … / DELETE t FROM t JOIN …
    si commencepar(majuscule(c), "FROM ")
      c = rogner(souschaine(c, 6))
    finsi
    locale pf = position(" FROM ", " " + majuscule(c) + " ")
    si pf > 1
      pr.from = rogner(souschaine(c, pf + 5))
      c = rogner(gauche(c, pf - 1))
    sinon
      pr.from = ""
    finsi
    pr.cible = c
    pr.where = BL_SEC_TXT(toks, s, "WHERE")
    si s.OUTPUT <> nul
      pr.complexe = vrai
    finsi
  cas u = "MERGE"
    nd.genre = "MERGE"
    locale s = BL_SECTIONS(toks, d, f, {{"CIBLE", "MERGE"}, {"SOURCE", "USING"}, {"ON", "ON"}, {"ACTIONS", "WHEN"}})
    locale c = BL_SEC_TXT(toks, s, "CIBLE")
    si commencepar(majuscule(c), "INTO ")
      c = rogner(souschaine(c, 6))
    finsi
    pr.cible = c
    pr.source = BL_SEC_TXT(toks, s, "SOURCE")
    pr.on = BL_SEC_TXT(toks, s, "ON")
    si s.ACTIONS <> nul
      pr.actions = "WHEN " + BL_TXT(toks, s.ACTIONS.d, f)
    finsi
  cas u = "EXEC" ou u = "EXECUTE" ou u = "CALL"
    BL_CLASSER_EXEC(P, nd, d, f)
  cas u = "SET" et (k2 = "V" ou k2 = "W") et (o3 = "=" ou o3 = "+=" ou o3 = "-=")
    && SET @x = expression
    BL_AFFECTATION(P, nd, d + 1, f)
  cas u = "SET"
    nd.genre = "SET"
    pr.variable = BL_TXT(toks, d + 1, f)
    pr.valeur = ""
    pr.option = vrai
  cas u = "DECLARE"
    BL_CLASSER_DECLARE(P, nd, d, f)
  cas u = "CREATE"
    locale g = ""
    pour i = d + 1 a min(f, d + 5)
      si toks[i].u = "TABLE" ou toks[i].u = "VIEW" ou toks[i].u = "MATERIALIZED"
        g = toks[i].u
        sortir
      finsi
    suivant
    si g <> ""
      nd.genre = sisinon(g = "TABLE", "TABLE", sisinon(g = "VIEW", "VIEW", "MATVIEW"))
      locale k = d + 1
      tantque k <= f et toks[k].u <> "TABLE" et toks[k].u <> "VIEW"
        k += 1
      fintantque
      k += 1
      tantque k <= f et (toks[k].u = "IF" ou toks[k].u = "NOT" ou toks[k].u = "EXISTS")
        k += 1
      fintantque
      pr.nom = sisinon(k <= f, toks[k].o, "")
      locale pa = BL_CHERCHER0(toks, k, f, "AS")
      si pa > 0
        pr.requete = BL_TXT_FORMATE(toks, pa + 1, f)
        pr.colonnes = ""
      sinonsi k + 1 <= f et toks[k + 1].o = "("
        pr.colonnes = BL_TXT(toks, k + 2, f - 1)
        pr.requete = ""
      finsi
    finsi
  cas u = "BEGIN" ou u = "COMMIT" ou u = "ROLLBACK" ou (u = "SAVE" et (u2 = "TRAN" ou u2 = "TRANSACTION"))
    nd.genre = "TRANSACTION"
    pr.action = sisinon(u = "BEGIN", "BEGIN", sisinon(u = "SAVE", "SAVE", u))
  cas u = "RETURN" ou u = "SUSPEND" ou u = "EXIT" ou u = "LEAVE"
    nd.genre = "RETURN"
    pr.valeur = sisinon(u = "RETURN", BL_TXT(toks, d + 1, f), u)
  cas u = "RAISERROR" ou u = "THROW" ou u = "RAISE" ou u = "EXCEPTION" ou u = "SIGNAL"
    nd.genre = "RAISE"
    pr.message = BL_TXT(toks, d + 1, f)
  cas u = "BULK"
    nd.genre = "CSV"
    pr.sens = "import"
    pr.objet = sisinon(d + 2 <= f, toks[d + 2].o, "")
    pr.chemin = BL_PREMIERE_CHAINE(toks, d, f)
  cas u = "COPY"
    locale fmt = "CSV"
    si contient(UP, "JSON")
      fmt = "JSON"
    finsi
    nd.genre = fmt
    pr.chemin = BL_PREMIERE_CHAINE(toks, d, f)
    locale pto = BL_CHERCHER0(toks, d, f, "TO")
    locale pfr = BL_CHERCHER0(toks, d, f, "FROM")
    pr.sens = sisinon(pto > 0, "export", "import")
    locale lim = sisinon(pto > 0, pto, pfr)
    pr.objet = sisinon(lim > d + 1, BL_TXT(toks, d + 1, lim - 1), "")
  cas u = "REST" ou u = "EMAIL" ou u = "FTP" ou u = "CSV" ou u = "JSON" ou u = "XML"
    && pseudo-instructions d'E/S (dialecte studio)
    BL_CLASSER_ES(P, nd, d, f)
  cas (toks[d].k = "V" ou toks[d].k = "W") et (o2 = "=" ou o2 = ":=")
    && PSQL / PL/pgSQL : x = expression ; x := expression
    BL_AFFECTATION(P, nd, d, f)
  fincas
retourner

fonction BL_PROFONDEUR(toks, d, i)
  locale prof = 0
  pour k = d a i - 1
    si toks[k].o = "("
      prof += 1
    sinonsi toks[k].o = ")"
      prof -= 1
    finsi
  suivant
retourner prof

fonction BL_CIBLE_APRES(toks, d, f, mot)
  pour i = d a f
    si toks[i].u = mot et BL_PROFONDEUR(toks, d, i) = 0
      locale k = i + 1
      tantque k <= f et (toks[k].u = "INTO" ou toks[k].u = "FROM" ou toks[k].u = "TOP")
        k += 1
      fintantque
      si k <= f
        retourner toks[k].o
      finsi
    finsi
  suivant
retourner ""

fonction BL_PREMIERE_CHAINE(toks, d, f)
  pour i = d a f
    si toks[i].k = "S"
      locale s = toks[i].o
      si commencepar(s, "N")
        s = souschaine(s, 2)
      finsi
      retourner remplacertexte(souschaine(s, 2, #s - 2), "''", "'")
    finsi
  suivant
retourner ""

procedure BL_PARAMS_INSERT(toks, d, f, pr)
  && INSERT [INTO] cible [(colonnes)] source
  locale k = d + 1
  tantque k <= f et (toks[k].u = "INTO" ou toks[k].u = "OR" ou toks[k].u = "REPLACE" ou toks[k].u = "IGNORE")
    k += 1
  fintantque
  locale dc = k
  tantque k + 1 <= f et toks[k + 1].o = "."
    k += 2
  fintantque
  pr.cible = BL_TXT(toks, dc, k)
  k += 1
  pr.colonnes = ""
  si k <= f et toks[k].o = "("
    locale prof = 0
    locale j = k
    tantque j <= f
      si toks[j].o = "("
        prof += 1
      sinonsi toks[j].o = ")"
        prof -= 1
        si prof = 0
          sortir
        finsi
      finsi
      j += 1
    fintantque
    && (colonnes) sauf si c'est le début de la source (SELECT entre parenthèses)
    si k + 1 <= f et toks[k + 1].u <> "SELECT"
      pr.colonnes = BL_TXT(toks, k + 1, j - 1)
      k = j + 1
    finsi
  finsi
  locale fin_ = f
  locale pc = BL_CHERCHER0(toks, k, f, "ON")
  si pc > 0 et pc + 1 <= f et toks[pc + 1].u = "CONFLICT"
    fin_ = pc - 1
  finsi
  locale pm = BL_CHERCHER0(toks, k, f, "MATCHING")
  si pm > 0
    fin_ = pm - 1
  finsi
  pr.source = sisinon(k <= fin_, BL_TXT_FORMATE(toks, k, fin_), "")
retourner

procedure BL_AFFECTATION(P, nd, d, f)
  && d : la variable ; d+1 : « = » ou « := »
  locale toks = P.t
  locale fa = BL_FONCTION_APPELEE(toks, d + 2, f, P)
  si fa <> nul
    nd.genre = "CALL_FUNC"
    nd.props.variable = toks[d].o
    nd.props.fonction = fa.nom
    nd.props.arguments = fa.args
  sinon
    nd.genre = "SET"
    nd.props.variable = toks[d].o
    nd.props.valeur = BL_TXT(toks, d + 2, f)
    nd.props.operateur = toks[d + 1].o
  finsi
retourner

procedure BL_CLASSER_EXEC(P, nd, d, f)
  locale toks = P.t
  locale pr = nd.props
  locale k = d + 1
  locale UP = majuscule(nd.sql)
  && Firebird : EXECUTE PROCEDURE p … / EXECUTE STATEMENT …
  si k <= f et toks[k].u = "PROCEDURE"
    k += 1
  sinonsi k <= f et toks[k].u = "STATEMENT"
    nd.genre = "SQL"
    pr.dynamique = vrai
    pr.texte = BL_TXT(toks, k + 1, f)
    retourner
  finsi
  && EXEC (@sql) / EXEC(@sql)
  si k <= f et toks[k].o = "("
    nd.genre = "SQL"
    pr.dynamique = vrai
    pr.texte = BL_TXT(toks, k, f)
    retourner
  finsi
  && EXEC @ret = proc …
  pr.retour = ""
  si k + 1 <= f et toks[k].k = "V" et toks[k + 1].o = "="
    pr.retour = toks[k].o
    k += 2
  finsi
  locale dn = k
  tantque k + 1 <= f et toks[k + 1].o = "."
    k += 2
  fintantque
  locale nom = BL_TXT(toks, dn, k)
  locale court_ = majuscule(DERNIERE_PARTIE(nom))
  locale args = ""
  si k + 1 <= f
    args = BL_TXT(toks, k + 1, f)
    si commencepar(args, "(") et finitpar(args, ")")
      args = BL_SANS_PARENTHESES(args)
    finsi
  finsi
  && procédures système d'E/S
  faire cas
  cas court_ = "SP_SEND_DBMAIL"
    nd.genre = "EMAIL"
    pr.destinataires = BL_ARG_NOMME(toks, k, f, "@RECIPIENTS")
    pr.sujet = BL_ARG_NOMME(toks, k, f, "@SUBJECT")
    retourner
  cas court_ = "SP_INVOKE_EXTERNAL_REST_ENDPOINT" ou court_ = "SP_OACREATE" ou court_ = "SP_OAMETHOD"
    nd.genre = "REST"
    pr.url = BL_ARG_NOMME(toks, k, f, "@URL")
    si pr.url = ""
      pr.url = BL_PREMIERE_CHAINE(toks, k, f)
    finsi
    pr.methode = BL_ARG_NOMME(toks, k, f, "@METHOD")
    retourner
  cas court_ = "XP_CMDSHELL"
    locale cmd = minuscule(BL_PREMIERE_CHAINE(toks, k, f))
    si contient(cmd, "ftp") ou contient(cmd, "sftp") ou contient(cmd, "winscp")
      nd.genre = "FTP"
      pr.sens = sisinon(contient(cmd, "get"), "import", "export")
      pr.chemin = cmd
      pr.serveur = ""
      retourner
    finsi
    si contient(cmd, "curl") ou contient(cmd, "http")
      nd.genre = "REST"
      pr.url = cmd
      pr.methode = ""
      retourner
    finsi
    si contient(cmd, "bcp") ou contient(cmd, ".csv")
      nd.genre = "CSV"
      pr.sens = sisinon(contient(cmd, " in "), "import", "export")
      pr.chemin = cmd
      pr.objet = ""
      retourner
    finsi
  cas court_ = "SP_EXECUTESQL"
    nd.genre = "SQL"
    pr.dynamique = vrai
    pr.texte = args
    retourner
  fincas
  nd.genre = "CALL_PROC"
  pr.procedure = nom
  pr.arguments = args
retourner

fonction BL_ARG_NOMME(toks, d, f, nom)
  pour i = d a f - 2
    si toks[i].u = nom et toks[i + 1].o = "="
      locale v = toks[i + 2]
      si v.k = "S"
        locale s = v.o
        si commencepar(s, "N")
          s = souschaine(s, 2)
        finsi
        retourner remplacertexte(souschaine(s, 2, #s - 2), "''", "'")
      finsi
      retourner v.o
    finsi
  suivant
retourner ""

procedure BL_CLASSER_DECLARE(P, nd, d, f)
  locale toks = P.t
  locale pr = nd.props
  && DECLARE c CURSOR [options] FOR SELECT …  (T-SQL) / DECLARE c CURSOR FOR (SELECT …) (PSQL)
  locale pc = BL_CHERCHER0(toks, d, f, "CURSOR")
  si pc > 0
    nd.genre = "DECLARE"
    locale nomc = toks[d + 1].o
    locale pf = BL_CHERCHER0(toks, pc, f, "FOR")
    locale req = sisinon(pf > 0, BL_SANS_PARENTHESES(BL_TXT(toks, pf + 1, f)), "")
    P.curseurs[majuscule(nomc)] = req
    P.dernier_curseur = nomc
    pr.variables = nomc + " (curseur)"
    pr.curseur = nomc
    pr.requete = req
    retourner
  finsi
  && DECLARE @t TABLE (…) : variable table -> bloc Données
  si d + 2 <= f et toks[d + 2].u = "TABLE"
    nd.genre = "TABLE"
    pr.nom = toks[d + 1].o
    pr.colonnes = sisinon(d + 4 <= f, BL_TXT(toks, d + 4, f - 1), "")
    pr.variable = vrai
    retourner
  finsi
  nd.genre = "DECLARE"
  locale k = d + 1
  si k <= f et toks[k].u = "VARIABLE"
    k += 1
  finsi
  pr.variables = BL_TXT(toks, k, f)
retourner

procedure BL_CLASSER_ES(P, nd, d, f)
  && REST GET 'url' · EMAIL TO 'dest' SUBJECT 'sujet' · FTP PUT 'chemin' [ON 'serveur'] ·
  && CSV|JSON|XML EXPORT objet TO 'chemin' / IMPORT objet FROM 'chemin'
  locale toks = P.t
  locale pr = nd.props
  locale u = toks[d].u
  nd.genre = u
  faire cas
  cas u = "REST"
    pr.methode = sisinon(d + 1 <= f, toks[d + 1].u, "GET")
    pr.url = BL_PREMIERE_CHAINE(toks, d, f)
  cas u = "EMAIL"
    pr.destinataires = BL_PREMIERE_CHAINE(toks, d, f)
    locale ps = BL_CHERCHER0(toks, d, f, "SUBJECT")
    pr.sujet = sisinon(ps > 0, BL_PREMIERE_CHAINE(toks, ps, f), "")
  cas u = "FTP"
    pr.sens = sisinon(d + 1 <= f et toks[d + 1].u = "GET", "import", "export")
    pr.chemin = BL_PREMIERE_CHAINE(toks, d, f)
    locale po = BL_CHERCHER0(toks, d, f, "ON")
    pr.serveur = sisinon(po > 0, BL_PREMIERE_CHAINE(toks, po, f), "")
  autrement
    pr.sens = sisinon(d + 1 <= f et toks[d + 1].u = "IMPORT", "import", "export")
    pr.objet = sisinon(d + 2 <= f, toks[d + 2].o, "")
    pr.chemin = BL_PREMIERE_CHAINE(toks, d, f)
  fincas
retourner

&&
&& Index des nœuds : id -> {noeud, liste, pos, parent} (chemin stable « corps.3/alors.1 »)
&&

fonction BL_SOUS_LISTES(nd)
  locale r = {}
  locale g = nd.genre
  faire cas
  cas g = "IF"
    inserer(r, {cle = "alors", liste = nd.alors, lib = "ALORS"})
    inserer(r, {cle = "sinon", liste = nd.sinon, lib = "SINON"})
  cas g = "CASE"
    pour k = 1 a #nd.branches
      inserer(r, {cle = "b" + k, liste = nd.branches[k].corps, lib = "QUAND " + COURT(nd.branches[k].condition, 40), branche = k})
    suivant
    inserer(r, {cle = "sinon", liste = nd.sinon, lib = "SINON"})
  cas g = "WHILE" ou g = "FOR" ou g = "FOREACH" ou g = "CURSOR"
    inserer(r, {cle = "corps", liste = nd.corps, lib = "RÉPÉTER"})
  cas g = "TRY"
    inserer(r, {cle = "essai", liste = nd.essai, lib = "ESSAYER"})
    inserer(r, {cle = "capture", liste = nd.capture, lib = "EN CAS D'ERREUR"})
  fincas
retourner r

fonction BL_COMPOSE(nd)
  locale g = nd.genre
retourner g = "IF" ou g = "CASE" ou g = "WHILE" ou g = "FOR" ou g = "FOREACH" ou g = "CURSOR" ou g = "TRY"

procedure BL_NUMEROTER(M)
  M.index = {}
  M.seq = 0
  BL_NUM_LISTE(M, M.corps, "corps", nul, 0)
retourner

procedure BL_NUM_LISTE(M, liste, chemin, parent, prof)
  pour k = 1 a #liste
    locale nd = liste[k]
    M.seq += 1
    nd.id = M.seq
    nd.chemin = chemin + "." + k
    nd.prof = prof
    nd.c_poids = nul
    si nd.dial_src = nul
      nd.dial_src = M.dialecte
    finsi
    si nd.comm = nul
      nd.comm = {}
    finsi
    si nd.props = nul
      nd.props = {}
    finsi
    M.index[chaine(nd.id)] = {noeud = nd, liste = liste, pos = k, parent = parent}
    pour chaque sl dans BL_SOUS_LISTES(nd)
      BL_NUM_LISTE(M, sl.liste, nd.chemin + "/" + sl.cle, nd, prof + 1)
    suivant
  suivant
retourner

fonction BL_NB_BLOCS(liste)
  locale n = 0
  pour chaque nd dans liste
    n += 1
    pour chaque sl dans BL_SOUS_LISTES(nd)
      n += BL_NB_BLOCS(sl.liste)
    suivant
  suivant
retourner n

fonction BL_COMPLEXITE(liste)
  && complexité cyclomatique approchée : 1 + décisions
  locale n = 0
  pour chaque nd dans liste
    locale g = nd.genre
    si g = "IF" ou g = "WHILE" ou g = "FOR" ou g = "FOREACH" ou g = "CURSOR" ou g = "TRY"
      n += 1
    sinonsi g = "CASE"
      n += #nd.branches
    finsi
    pour chaque sl dans BL_SOUS_LISTES(nd)
      n += BL_COMPLEXITE(sl.liste)
    suivant
  suivant
retourner n

&&
&& Titres et résumés d'un bloc (affichage)
&&

fonction BL_TITRE(nd)
  && titre mis en cache sur le bloc (il peut demander un découpage lexical : coûteux à chaque image)
  si nd.c_titre = nul
    nd.c_titre = BL_TITRE_CALCUL(nd)
  finsi
retourner nd.c_titre

fonction BL_CHIPS(nd)
  si nd.c_chips = nul
    nd.c_chips = BL_CHIPS_CALCUL(nd)
  finsi
retourner nd.c_chips

procedure BL_OUBLIER(nd)
  && le bloc a changé : ses valeurs mises en cache sont recalculées au prochain dessin
  nd.c_titre = nul
  nd.c_chips = nul
  nd.c_poids = nul
retourner

fonction BL_TITRE_CALCUL(nd)
  locale t = BLOC_TYPE(nd.genre)
  locale pr = nd.props
  locale g = nd.genre
  faire cas
  cas g = "SELECT"
    locale src = BL_TABLES_SOURCES(pr.from)
    retourner "SELECT" + sisinon(src = "", "", " · " + src) + sisinon(pr.into = nul ou pr.into = "", "", " » " + pr.into)
  cas g = "INSERT" ou g = "UPDATE" ou g = "DELETE" ou g = "MERGE" ou g = "UPSERT"
    retourner t.lib + " · " + DERNIERE_PARTIE(sisinon(pr.cible = nul, "?", pr.cible))
  cas g = "IF"
    retourner "SI " + COURT(pr.condition, 60)
  cas g = "CASE"
    retourner "CASE · " + #nd.branches + " cas"
  cas g = "WHILE"
    retourner "TANT QUE " + COURT(pr.condition, 50)
  cas g = "FOR"
    retourner "POUR " + sisinon(pr.variable = nul, "", pr.variable) + sisinon(pr.debut = nul, "", " = " + pr.debut + " … " + sisinon(pr.fin = nul, "", pr.fin))
  cas g = "FOREACH"
    retourner "POUR CHAQUE ligne · " + COURT(BL_TABLES_SOURCES(BL_FROM_DE(pr.requete)), 40)
  cas g = "CURSOR"
    retourner "CURSEUR " + sisinon(pr.curseur = nul, "", pr.curseur)
  cas g = "TRY"
    retourner "ESSAYER / INTERCEPTER"
  cas g = "CALL_PROC"
    retourner "APPEL " + DERNIERE_PARTIE(sisinon(pr.procedure = nul, "?", pr.procedure))
  cas g = "CALL_FUNC"
    retourner sisinon(pr.variable = nul ou pr.variable = "", "", pr.variable + " = ") + DERNIERE_PARTIE(sisinon(pr.fonction = nul, "?", pr.fonction)) + "()"
  cas g = "TABLE" ou g = "VIEW" ou g = "MATVIEW"
    retourner t.lib + " · " + sisinon(pr.nom = nul, "?", pr.nom)
  cas g = "CSV" ou g = "JSON" ou g = "XML"
    retourner g + " · " + sisinon(pr.sens = "import", "import ", "export ") + COURT(sisinon(pr.chemin = nul ou pr.chemin = "", pr.objet, pr.chemin), 40)
  cas g = "REST"
    retourner "REST " + sisinon(pr.methode = nul, "", pr.methode + " ") + COURT(pr.url, 46)
  cas g = "EMAIL"
    retourner "EMAIL → " + COURT(pr.destinataires, 40)
  cas g = "FTP"
    retourner "FTP · " + COURT(pr.chemin, 44)
  cas g = "DECLARE"
    retourner "DECLARE " + COURT(pr.variables, 50)
  cas g = "SET"
    retourner sisinon(pr.option = vrai, "SET " + COURT(pr.variable, 50), COURT(pr.variable, 24) + " = " + COURT(pr.valeur, 40))
  cas g = "TRANSACTION"
    retourner "TRANSACTION · " + sisinon(pr.action = nul, "", pr.action)
  cas g = "RETURN"
    retourner "RETOUR " + COURT(pr.valeur, 40)
  cas g = "RAISE"
    retourner "ERREUR " + COURT(pr.message, 50)
  fincas
  si pr.dynamique = vrai
    retourner "SQL dynamique " + COURT(pr.texte, 40)
  finsi
retourner COURT(remplacertexte(sisinon(nd.sql = nul, "", nd.sql), car(10), " "), 60)

fonction BL_FROM_DE(req)
  si req = nul
    retourner ""
  finsi
  locale u = majuscule(req)
  locale p = position("FROM ", u)
  si p = 0
    retourner ""
  finsi
  locale r = souschaine(req, p + 5)
  locale pw = position(" WHERE ", majuscule(" " + r))
  si pw > 0
    r = gauche(r, pw - 1)
  finsi
  locale pinto = position(" INTO ", majuscule(" " + r))
  si pinto > 0
    r = gauche(r, pinto - 1)
  finsi
retourner r

fonction BL_CHIPS_CALCUL(nd)
  && pastilles de paramètres affichées sur le bloc : {{texte, couleur}}
  locale r = {}
  locale pr = nd.props
  locale g = nd.genre
  locale rouge = FAMILLE("DONNEES").coul
  si g = "SELECT"
    pour chaque t dans decouper(BL_TABLES_SOURCES(pr.from), ", ")
      si t <> ""
        inserer(r, {texte = t, coul = rouge})
      finsi
    suivant
    si pr.where <> nul et pr.where <> ""
      inserer(r, {texte = "où " + COURT(pr.where, 34), coul = "#64748B"})
    finsi
  sinonsi g = "INSERT" ou g = "UPDATE" ou g = "DELETE" ou g = "MERGE" ou g = "UPSERT"
    inserer(r, {texte = DERNIERE_PARTIE(sisinon(pr.cible = nul, "?", pr.cible)), coul = rouge})
    si pr.where <> nul et pr.where <> ""
      inserer(r, {texte = "où " + COURT(pr.where, 34), coul = "#64748B"})
    finsi
  sinonsi g = "CALL_PROC" ou g = "CALL_FUNC"
    si pr.arguments <> nul et pr.arguments <> ""
      inserer(r, {texte = COURT(pr.arguments, 40), coul = "#64748B"})
    finsi
  finsi
retourner r

&&
&& Génération : modèle -> SQL
&&

procedure BL_L(W, niv, texte_)
  pour chaque l dans decouper(chaine(texte_), car(10))
    inserer(W.lignes, espace(niv * 4) + l)
  suivant
retourner

fonction BL_GENERER(M, dialecte_)
  globale bl_vars_courantes
  locale dial = sisinon(dialecte_ = nul, M.dialecte, dialecte_)
  locale W = {lignes = {}, d = dial, source = M.dialecte}
  bl_vars_courantes = sisinon(M.vars = nul, {}, M.vars)
  pour chaque c dans M.commentaire
    BL_L(W, 0, "-- " + c)
  suivant
  locale e = M.entete
  si e = nul
    BL_GEN_LISTE(W, M.corps, 0)
    retourner joindre(W.lignes, car(10))
  finsi
  si e.vue
    && vue : en-tête + requête
    BL_L(W, 0, BL_ENTETE_TEXTE(e, dial, M.dialecte))
    BL_GEN_LISTE(W, M.corps, 1)
    retourner joindre(W.lignes, car(10))
  finsi
  BL_L(W, 0, BL_ENTETE_TEXTE(e, dial, M.dialecte))
  && déclarations en tête (PSQL, PL/pgSQL), puis le corps entre BEGIN et END
  && PSQL et PL/pgSQL : toutes les déclarations du premier niveau passent avant BEGIN
  locale decl = {}
  locale reste = {}
  pour chaque nd dans M.corps
    si nd.genre = "DECLARE" et dial <> "tsql"
      inserer(decl, nd)
    sinonsi nd.genre = "SET" et nd.props.option = vrai et dial <> "tsql"
      && SET NOCOUNT ON… : sans objet hors SQL Server
    sinon
      inserer(reste, nd)
    finsi
  suivant
  si dial = "tsql" et e.genre = "FONCTION" et commencepar(majuscule(rogner(sisinon(e.retour = nul, "", e.retour))), "TABLE")
    && fonction table en ligne : RETURN (SELECT …) sans BEGIN … END
    BL_GEN_LISTE(W, M.corps, 1)
    retourner joindre(W.lignes, car(10))
  finsi
  si dial = "pgsql"
    si #decl > 0
      BL_L(W, 0, "DECLARE")
    finsi
    pour chaque nd dans decl
      BL_GEN_NOEUD(W, nd, 1)
    suivant
    BL_L(W, 0, "BEGIN")
    BL_GEN_LISTE(W, reste, 1)
    BL_L(W, 0, "END;")
    BL_L(W, 0, "$$;")
  sinonsi dial = "psql"
    pour chaque nd dans decl
      BL_GEN_NOEUD(W, nd, 0)
    suivant
    BL_L(W, 0, "BEGIN")
    BL_GEN_LISTE(W, reste, 1)
    BL_L(W, 0, "END")
  sinon
    BL_L(W, 0, "BEGIN")
    BL_GEN_LISTE(W, M.corps, 1)
    BL_L(W, 0, "END")
  finsi
retourner joindre(W.lignes, car(10))

fonction BL_ENTETE_TEXTE(e, dial, source)
  && même dialecte : l'en-tête d'origine ; sinon il est reconstruit
  si dial = source et e.texte <> nul et e.texte <> ""
    locale t = e.texte
    si dial = "pgsql" et non contient(t, "$$")
      t = t + " $$"
    finsi
    retourner BL_ENTETE_LIGNES(t)
  finsi
  locale mot = {PROCEDURE = "PROCEDURE", FONCTION = "FUNCTION", DECLENCHEUR = "TRIGGER", VUE = "VIEW", VUE_MAT = "MATERIALIZED VIEW", TABLE = "TABLE"}
  locale g = sisinon(mot[e.genre] = nul, "PROCEDURE", mot[e.genre])
  locale ps = {}
  locale sorties_ = {}
  pour chaque p dans e.params
    si p.sortie et dial = "psql"
      inserer(sorties_, BL_PARAM_TEXTE(p, dial))
    sinon
      inserer(ps, BL_PARAM_TEXTE(p, dial))
    finsi
  suivant
  pour chaque p dans sisinon(e.sorties = nul, {}, e.sorties)
    si dial = "psql"
      inserer(sorties_, BL_PARAM_TEXTE(p, dial))
    sinon
      p.sortie = vrai
      inserer(ps, BL_PARAM_TEXTE(p, dial))
    finsi
  suivant
  locale nom = sisinon(e.nom = nul, "NOUVELLE_PROCEDURE", e.nom)
  si e.vue
    retourner sisinon(dial = "tsql", "CREATE OR ALTER ", sisinon(dial = "psql", "CREATE OR ALTER ", "CREATE OR REPLACE ")) + g + " " + nom + " AS"
  finsi
  faire cas
  cas dial = "tsql"
    locale t = "CREATE OR ALTER " + g + " " + nom
    si #ps > 0
      t = t + car(10) + "    " + joindre(ps, "," + car(10) + "    ")
    finsi
    si e.genre = "FONCTION" et e.retour <> nul et e.retour <> ""
      t = t + car(10) + "RETURNS " + e.retour
    finsi
    retourner t + car(10) + "AS"
  cas dial = "psql"
    locale t = "CREATE OR ALTER " + g + " " + majuscule(nom)
    si #ps > 0
      t = t + " (" + car(10) + "    " + joindre(ps, "," + car(10) + "    ") + ")"
    finsi
    si #sorties_ > 0
      t = t + car(10) + "RETURNS (" + car(10) + "    " + joindre(sorties_, "," + car(10) + "    ") + ")"
    sinonsi e.retour <> nul et e.retour <> ""
      t = t + car(10) + "RETURNS " + e.retour
    finsi
    retourner t + car(10) + "AS"
  fincas
  locale t = "CREATE OR REPLACE " + g + " " + minuscule(nom) + "(" + joindre(ps, ", ") + ")"
  si e.genre = "FONCTION" et e.retour <> nul et e.retour <> ""
    t = t + car(10) + "RETURNS " + e.retour
  finsi
retourner t + car(10) + "LANGUAGE plpgsql" + car(10) + "AS $$"

fonction BL_ENTETE_LIGNES(t)
  && « CREATE … PROCEDURE x @a INT, @b INT AS » : un paramètre par ligne, AS à la ligne
  locale u = majuscule(t)
  si finitpar(u, " AS")
    t = gauche(t, #t - 3) + car(10) + "AS"
  finsi
retourner t

fonction BL_PARAM_TEXTE(p, dial)
  locale nom = remplacertexte(remplacertexte(p.nom, "@", ""), ":", "")
  locale t = sisinon(p.type = nul, "", p.type)
  faire cas
  cas dial = "tsql"
    retourner "@" + nom + " " + t + sisinon(p.defaut <> nul et p.defaut <> "", " = " + p.defaut, "") + sisinon(p.sortie, " OUTPUT", "")
  cas dial = "psql"
    retourner majuscule(nom) + " " + t + sisinon(p.defaut <> nul et p.defaut <> "" et non p.sortie, " = " + p.defaut, "")
  fincas
retourner sisinon(p.sortie, "INOUT ", "") + minuscule(nom) + " " + t + sisinon(p.defaut <> nul et p.defaut <> "", " DEFAULT " + p.defaut, "")

procedure BL_GEN_LISTE(W, liste, niv)
  pour chaque nd dans liste
    BL_GEN_NOEUD(W, nd, niv)
  suivant
retourner

procedure BL_GEN_CORPS(W, liste, niv)
  && T-SQL / PSQL : BEGIN … END autour d'une liste (sauf instruction unique simple)
  si W.d = "pgsql"
    BL_GEN_LISTE(W, liste, niv + 1)
    retourner
  finsi
  BL_L(W, niv, "BEGIN")
  si #liste = 0 et W.d = "tsql"
    BL_L(W, niv + 1, "RETURN;")
  sinon
    BL_GEN_LISTE(W, liste, niv + 1)
  finsi
  BL_L(W, niv, "END")
retourner

fonction BL_COND(W, c)
  && condition selon le dialecte : parenthèses obligatoires en PSQL
  c = BL_CONVERTIR_TEXTE(sisinon(c = nul, "1 = 1", c), W.source, W.d)
  si W.d = "psql"
    retourner "(" + BL_SANS_PARENTHESES(c) + ")"
  finsi
retourner c

procedure BL_GEN_NOEUD(W, nd, niv)
  pour chaque c dans nd.comm
    BL_L(W, niv, "-- " + c)
  suivant
  locale g = nd.genre
  locale pr = nd.props
  locale d = W.d
  faire cas
  cas g = "IF"
    BL_L(W, niv, "IF " + BL_COND(W, pr.condition) + sisinon(d = "tsql", "", " THEN"))
    BL_GEN_CORPS(W, nd.alors, niv)
    si #nd.sinon > 0
      BL_L(W, niv, "ELSE")
      BL_GEN_CORPS(W, nd.sinon, niv)
    finsi
    si d = "pgsql"
      BL_L(W, niv, "END IF;")
    finsi
  cas g = "CASE"
    pour k = 1 a #nd.branches
      locale b = nd.branches[k]
      si d = "pgsql"
        BL_L(W, niv, sisinon(k = 1, "IF ", "ELSIF ") + BL_COND(W, b.condition) + " THEN")
        BL_GEN_LISTE(W, b.corps, niv + 1)
      sinon
        BL_L(W, niv, sisinon(k = 1, "", "ELSE ") + "IF " + BL_COND(W, b.condition) + sisinon(d = "psql", " THEN", ""))
        BL_GEN_CORPS(W, b.corps, niv)
      finsi
    suivant
    si #nd.sinon > 0
      BL_L(W, niv, "ELSE")
      si d = "pgsql"
        BL_GEN_LISTE(W, nd.sinon, niv + 1)
      sinon
        BL_GEN_CORPS(W, nd.sinon, niv)
      finsi
    finsi
    si d = "pgsql"
      BL_L(W, niv, "END IF;")
    finsi
  cas g = "WHILE"
    BL_L(W, niv, "WHILE " + BL_COND(W, pr.condition) + sisinon(d = "psql", " DO", sisinon(d = "pgsql", " LOOP", "")))
    BL_GEN_CORPS(W, nd.corps, niv)
    si d = "pgsql"
      BL_L(W, niv, "END LOOP;")
    finsi
  cas g = "CURSOR"
    BL_GEN_CURSEUR(W, nd, niv)
  cas g = "FOREACH"
    BL_GEN_FOREACH(W, nd, niv)
  cas g = "FOR"
    BL_GEN_FOR(W, nd, niv)
  cas g = "TRY"
    faire cas
    cas d = "tsql"
      BL_L(W, niv, "BEGIN TRY")
      BL_GEN_LISTE(W, nd.essai, niv + 1)
      BL_L(W, niv, "END TRY")
      BL_L(W, niv, "BEGIN CATCH")
      BL_GEN_LISTE(W, nd.capture, niv + 1)
      BL_L(W, niv, "END CATCH")
    cas d = "psql"
      BL_L(W, niv, "BEGIN")
      BL_GEN_LISTE(W, nd.essai, niv + 1)
      BL_L(W, niv + 1, "WHEN ANY DO")
      BL_GEN_CORPS(W, nd.capture, niv + 1)
      BL_L(W, niv, "END")
    autrement
      BL_L(W, niv, "BEGIN")
      BL_GEN_LISTE(W, nd.essai, niv + 1)
      BL_L(W, niv, "EXCEPTION WHEN OTHERS THEN")
      BL_GEN_LISTE(W, nd.capture, niv + 1)
      BL_L(W, niv, "END;")
    fincas
  autrement
    BL_L(W, niv, BL_SQL_SIMPLE(nd, W))
  fincas
retourner

procedure BL_GEN_CURSEUR(W, nd, niv)
  locale pr = nd.props
  locale d = W.d
  locale c = sisinon(pr.curseur = nul ou pr.curseur = "", "cur", pr.curseur)
  si pr.complet <> vrai et d = W.source
    && curseur relu dans le code : DECLARE / OPEN / FETCH sont des blocs à part
    BL_L(W, niv, "WHILE " + BL_COND(W, pr.condition) + sisinon(d = "psql", " DO", sisinon(d = "pgsql", " LOOP", "")))
    BL_GEN_CORPS(W, nd.corps, niv)
    si d = "pgsql"
      BL_L(W, niv, "END LOOP;")
    finsi
    retourner
  finsi
  locale req = BL_CONVERTIR_TEXTE(sisinon(pr.requete = nul ou pr.requete = "", "SELECT 1", pr.requete), W.source, d)
  faire cas
  cas d = "tsql"
    BL_L(W, niv, "DECLARE " + c + " CURSOR LOCAL FAST_FORWARD FOR")
    BL_L(W, niv + 1, req + ";")
    BL_L(W, niv, "OPEN " + c + ";")
    locale vf = BL_CONVERTIR_TEXTE(sisinon(pr.variables = nul ou pr.variables = "", "@ligne", pr.variables), W.source, d)
    BL_L(W, niv, "FETCH NEXT FROM " + c + " INTO " + vf + ";")
    BL_L(W, niv, "WHILE @@FETCH_STATUS = 0")
    BL_L(W, niv, "BEGIN")
    BL_GEN_LISTE(W, nd.corps, niv + 1)
    BL_L(W, niv + 1, "FETCH NEXT FROM " + c + " INTO " + vf + ";")
    BL_L(W, niv, "END")
    BL_L(W, niv, "CLOSE " + c + ";")
    BL_L(W, niv, "DEALLOCATE " + c + ";")
  cas d = "psql"
    BL_L(W, niv, "FOR " + req + sisinon(pr.variables = nul ou pr.variables = "", "", " INTO " + pr.variables) + " AS CURSOR " + c + " DO")
    BL_GEN_CORPS(W, nd.corps, niv)
  autrement
    BL_L(W, niv, "FOR " + sisinon(pr.variables = nul ou pr.variables = "", "rec", pr.variables) + " IN " + req + " LOOP")
    BL_GEN_LISTE(W, nd.corps, niv + 1)
    BL_L(W, niv, "END LOOP;")
  fincas
retourner

procedure BL_GEN_FOREACH(W, nd, niv)
  locale pr = nd.props
  locale d = W.d
  locale req = sisinon(pr.requete = nul ou pr.requete = "", "SELECT 1", pr.requete)
  faire cas
  cas d = "psql"
    locale r = req
    si pr.variables <> nul et pr.variables <> "" et non contient(majuscule(r), " INTO ")
      r = r + car(10) + "INTO " + pr.variables
    finsi
    BL_L(W, niv, "FOR " + r + " DO")
    BL_GEN_CORPS(W, nd.corps, niv)
  cas d = "tsql"
    && T-SQL : un curseur rapide
    locale c2 = {genre = "CURSOR", props = {curseur = "cur_ligne", requete = BL_SANS_INTO(req), variables = pr.variables, complet = vrai}, ;
                 corps = nd.corps, comm = {}}
    BL_GEN_CURSEUR(W, c2, niv)
  autrement
    BL_L(W, niv, "FOR " + sisinon(pr.variables = nul ou pr.variables = "", "rec", remplacertexte(pr.variables, ":", "")) + " IN " + BL_SANS_INTO(req) + " LOOP")
    BL_GEN_LISTE(W, nd.corps, niv + 1)
    BL_L(W, niv, "END LOOP;")
  fincas
retourner

fonction BL_SANS_INTO(req)
  locale u = majuscule(req)
  locale p = position(" INTO ", u)
  si p = 0
    p = position(car(10) + "INTO ", u)
  finsi
  si p = 0
    retourner req
  finsi
retourner rogner(gauche(req, p - 1))

procedure BL_GEN_FOR(W, nd, niv)
  locale pr = nd.props
  locale d = W.d
  locale v = remplacertexte(remplacertexte(sisinon(pr.variable = nul ou pr.variable = "", "i", pr.variable), "@", ""), ":", "")
  locale a = sisinon(pr.debut = nul ou pr.debut = "", "1", pr.debut)
  locale b = sisinon(pr.fin = nul ou pr.fin = "", "10", pr.fin)
  faire cas
  cas d = "tsql"
    BL_L(W, niv, "DECLARE @" + v + " INT = " + a + ";")
    BL_L(W, niv, "WHILE @" + v + " <= " + b)
    BL_L(W, niv, "BEGIN")
    BL_GEN_LISTE(W, nd.corps, niv + 1)
    BL_L(W, niv + 1, "SET @" + v + " += 1;")
    BL_L(W, niv, "END")
  cas d = "psql"
    BL_L(W, niv, majuscule(v) + " = " + a + ";")
    BL_L(W, niv, "WHILE (" + majuscule(v) + " <= " + b + ") DO")
    BL_L(W, niv, "BEGIN")
    BL_GEN_LISTE(W, nd.corps, niv + 1)
    BL_L(W, niv + 1, majuscule(v) + " = " + majuscule(v) + " + 1;")
    BL_L(W, niv, "END")
  autrement
    BL_L(W, niv, "FOR " + v + " IN " + a + ".." + b + " LOOP")
    BL_GEN_LISTE(W, nd.corps, niv + 1)
    BL_L(W, niv, "END LOOP;")
  fincas
retourner

fonction BL_PV_FIN(t, d)
  && « ; » final (T-SQL, PSQL, PL/pgSQL) sauf s'il y est déjà
  t = rognerd(t)
  si finitpar(t, ";")
    retourner t
  finsi
  locale ls = decouper(t, car(10))
  si commencepar(rogner(ls[#ls]), "--")
    retourner t
  finsi
retourner t + ";"

fonction BL_SQL_SIMPLE(nd, W)
  && texte d'une instruction simple : le texte relu, sauf si ses paramètres ont été modifiés,
  && si le bloc vient de la palette ou si le dialecte cible est différent
  locale d = W.d
  locale g = nd.genre
  locale a_texte = nd.sql <> nul et nd.sql <> ""
  si a_texte et nd.modifie <> vrai
    si d = W.source
      retourner BL_PV_FIN(nd.sql, d)
    finsi
    && autre dialecte : les instructions de données gardent leur texte (converti),
    && les instructions procédurales sont régénérées
    si g = "SQL" et commencepar(majuscule(nd.sql), "PRINT") et d <> "tsql"
      locale msg = rogner(souschaine(nd.sql, 6))
      retourner sisinon(d = "pgsql", "RAISE NOTICE '%', " + BL_CONVERTIR_TEXTE(msg, W.source, d) + ";", "-- PRINT " + msg)
    finsi
    si g = "SELECT" et W.source = "tsql" et d <> "tsql" et BL_AFFECTATIONS_SELECT(nd.props.colonnes) <> nul
      && SELECT @a = x, @b = y FROM … -> SELECT x, y FROM … INTO :a, :b
      locale af = BL_AFFECTATIONS_SELECT(nd.props.colonnes)
      locale c2 = {genre = "SELECT", props = copier(nd.props), modifie = vrai, dial_src = W.source}
      c2.props.colonnes = BL_CONVERTIR_TEXTE(joindre(af.expr, ", "), W.source, d)
      locale vs = {}
      pour chaque v dans af.vars
        inserer(vs, sisinon(d = "psql", BL_VAR(v, d, vrai), BL_VAR(v, d, faux)))
      suivant
      c2.props.into = joindre(vs, ", ")
      c2.props.where = BL_CONVERTIR_TEXTE(sisinon(nd.props.where = nul, "", nd.props.where), W.source, d)
      retourner BL_PV_FIN(BL_SQL_DEPUIS_PARAMS(c2, d), d)
    finsi
    si g = "SELECT" ou g = "INSERT" ou g = "UPDATE" ou g = "DELETE" ou g = "MERGE" ou g = "SQL" ou g = "VIEW" ou ;
       g = "MATVIEW" ou (g = "TABLE" et nd.props.variable <> vrai)
      retourner BL_PV_FIN(BL_CONVERTIR_TEXTE(nd.sql, W.source, d), d)
    finsi
  finsi
  locale t = BL_SQL_DEPUIS_PARAMS(nd, d)
  si t = nul
    t = BL_CONVERTIR_TEXTE(sisinon(nd.sql = nul, "", nd.sql), W.source, d)
  sinonsi nd.dial_src <> nul et nd.dial_src <> d et non contient(t, "--")
    && gabarit rempli avec des fragments de l'autre dialecte (variables, fonctions)
    t = BL_CONVERTIR_TEXTE(t, nd.dial_src, d)
  finsi
retourner BL_PV_FIN(t, d)

fonction BL_AFFECTATIONS_SELECT(cols)
  && « @a = x, @b = y » -> {vars, expr} ; nul si ce n'est pas une liste d'affectations
  si cols = nul ou cols = ""
    retourner nul
  finsi
  locale r = {vars = {}, expr = {}}
  pour chaque m dans BL_MORCEAUX(cols)
    locale x = rogner(m)
    locale p = position("=", x)
    si non commencepar(x, "@") ou p = 0
      retourner nul
    finsi
    inserer(r.vars, rogner(gauche(x, p - 1)))
    inserer(r.expr, rogner(souschaine(x, p + 1)))
  suivant
retourner r

fonction BL_SQL_DEPUIS_PARAMS(nd, d)
  && gabarit SQL d'un bloc à partir de ses paramètres (nul : pas de gabarit, garder le texte)
  locale pr = nd.props
  locale g = nd.genre
  locale nl = car(10) + "    "
  si pr.complexe = vrai et nd.modifie <> vrai
    retourner nul
  finsi
  faire cas
  cas g = "SELECT"
    locale cols_ = sisinon(pr.colonnes = nul ou pr.colonnes = "", "*", pr.colonnes)
    locale into_vars = pr.into <> nul et pr.into <> "" et (commencepar(pr.into, "@") ou commencepar(pr.into, ":"))
    si into_vars et d = "tsql"
      && T-SQL : SELECT @a = x, @b = y
      locale vs = BL_MORCEAUX(pr.into)
      locale cs = BL_MORCEAUX(cols_)
      locale parts = {}
      pour k = 1 a #cs
        inserer(parts, sisinon(k <= #vs, BL_VAR(rogner(vs[k]), "tsql", faux) + " = ", "") + rogner(cs[k]))
      suivant
      cols_ = joindre(parts, ", ")
    finsi
    locale t = "SELECT " + cols_
    si pr.into <> nul et pr.into <> "" et d = "tsql" et non into_vars
      t = t + nl + "INTO " + pr.into
    finsi
    si into_vars et d = "pgsql"
      t = t + nl + "INTO " + remplacertexte(remplacertexte(pr.into, "@", ""), ":", "")
    finsi
    si pr.from <> nul et pr.from <> ""
      t = t + nl + "FROM " + pr.from
    finsi
    si pr.where <> nul et pr.where <> ""
      t = t + nl + "WHERE " + pr.where
    finsi
    si pr.groupby <> nul et pr.groupby <> ""
      t = t + nl + "GROUP BY " + pr.groupby
    finsi
    si pr.having <> nul et pr.having <> ""
      t = t + nl + "HAVING " + pr.having
    finsi
    si pr.orderby <> nul et pr.orderby <> ""
      t = t + nl + "ORDER BY " + pr.orderby
    finsi
    si pr.into <> nul et pr.into <> "" et d = "psql"
      locale vs2 = {}
      pour chaque v dans BL_MORCEAUX(pr.into)
        inserer(vs2, BL_VAR(rogner(v), "psql", vrai))
      suivant
      t = t + nl + "INTO " + joindre(vs2, ", ")
    finsi
    retourner t
  cas g = "INSERT"
    retourner "INSERT INTO " + sisinon(pr.cible = nul, "?", pr.cible) + sisinon(pr.colonnes = nul ou pr.colonnes = "", "", " (" + pr.colonnes + ")") + ;
              nl + sisinon(pr.source = nul ou pr.source = "", "VALUES (…)", pr.source)
  cas g = "UPSERT"
    pr = copier(pr)
    pr.source = BL_CONVERTIR_TEXTE(sisinon(pr.source = nul, "", pr.source), nd.dial_src, d)
    locale cle = sisinon(pr.cle = nul, "", BL_SANS_PARENTHESES(remplacertexte(remplacertexte(pr.cle, "(", ""), ")", "")))
    faire cas
    cas d = "psql"
      retourner "UPDATE OR INSERT INTO " + pr.cible + sisinon(pr.colonnes = nul ou pr.colonnes = "", "", " (" + pr.colonnes + ")") + nl + ;
                sisinon(pr.source = nul ou pr.source = "", "VALUES (…)", pr.source) + nl + "MATCHING (" + cle + ")"
    cas d = "tsql"
      retourner "MERGE INTO " + pr.cible + " AS cible" + nl + "USING (" + sisinon(pr.source = nul ou pr.source = "", "SELECT …", pr.source) + ") AS source" + ;
                nl + "ON cible." + cle + " = source." + cle + nl + "WHEN MATCHED THEN UPDATE SET …" + nl + ;
                "WHEN NOT MATCHED THEN INSERT" + sisinon(pr.colonnes = nul ou pr.colonnes = "", "", " (" + pr.colonnes + ")") + " VALUES (…)"
    fincas
    retourner "INSERT INTO " + pr.cible + sisinon(pr.colonnes = nul ou pr.colonnes = "", "", " (" + pr.colonnes + ")") + nl + ;
              sisinon(pr.source = nul ou pr.source = "", "VALUES (…)", pr.source) + nl + "ON CONFLICT (" + cle + ") DO UPDATE SET …"
  cas g = "UPDATE"
    locale t = "UPDATE " + sisinon(pr.cible = nul, "?", pr.cible) + nl + "SET " + sisinon(pr.set = nul ou pr.set = "", "…", pr.set)
    si pr.from <> nul et pr.from <> ""
      t = t + nl + "FROM " + pr.from
    finsi
    si pr.where <> nul et pr.where <> ""
      t = t + nl + "WHERE " + pr.where
    finsi
    retourner t
  cas g = "DELETE"
    locale t = ""
    si pr.from <> nul et pr.from <> "" et d = "tsql"
      t = "DELETE " + pr.cible + nl + "FROM " + pr.from
    sinonsi pr.from <> nul et pr.from <> ""
      t = "DELETE FROM " + pr.cible + nl + "USING " + pr.from
    sinon
      t = "DELETE FROM " + sisinon(pr.cible = nul, "?", pr.cible)
    finsi
    si pr.where <> nul et pr.where <> ""
      t = t + nl + "WHERE " + pr.where
    finsi
    retourner t
  cas g = "MERGE"
    retourner "MERGE INTO " + sisinon(pr.cible = nul, "?", pr.cible) + nl + "USING " + sisinon(pr.source = nul, "?", pr.source) + nl + ;
              "ON " + sisinon(pr.on = nul, "?", pr.on) + nl + sisinon(pr.actions = nul ou pr.actions = "", "WHEN MATCHED THEN UPDATE SET …", pr.actions)
  cas g = "CALL_PROC"
    locale a = sisinon(pr.arguments = nul, "", BL_CONVERTIR_TEXTE(pr.arguments, nd.dial_src, d))
    locale p = sisinon(pr.procedure = nul, "?", pr.procedure)
    faire cas
    cas d = "tsql"
      retourner "EXEC " + sisinon(pr.retour <> nul et pr.retour <> "", pr.retour + " = ", "") + p + sisinon(a = "", "", " " + a)
    cas d = "psql"
      retourner "EXECUTE PROCEDURE " + majuscule(DERNIERE_PARTIE(p)) + sisinon(a = "", "", " (" + a + ")")
    fincas
    retourner "CALL " + p + "(" + a + ")"
  cas g = "CALL_FUNC"
    locale v = BL_VAR(sisinon(pr.variable = nul ou pr.variable = "", "resultat", pr.variable), d, faux)
    locale a = BL_CONVERTIR_TEXTE(sisinon(pr.arguments = nul, "", pr.arguments), nd.dial_src, d)
    locale fn = sisinon(pr.fonction = nul, "?", pr.fonction)
    faire cas
    cas d = "tsql"
      retourner "SET " + v + " = " + fn + "(" + a + ")"
    cas d = "psql"
      retourner v + " = " + majuscule(DERNIERE_PARTIE(fn)) + "(" + a + ")"
    fincas
    retourner v + " := " + fn + "(" + a + ")"
  cas g = "SET"
    si pr.option = vrai
      retourner sisinon(d = "tsql", "SET " + pr.variable, "-- SET " + pr.variable + " (option T-SQL)")
    finsi
    locale v = BL_VAR(sisinon(pr.variable = nul, "x", pr.variable), d, faux)
    locale val = BL_CONVERTIR_TEXTE(sisinon(pr.valeur = nul, "NULL", pr.valeur), nd.dial_src, d)
    faire cas
    cas d = "tsql"
      retourner "SET " + v + " = " + val
    cas d = "psql"
      retourner v + " = " + val
    fincas
    retourner v + " := " + val
  cas g = "DECLARE"
    si pr.curseur <> nul et pr.curseur <> ""
      faire cas
      cas d = "tsql"
        retourner "DECLARE " + pr.curseur + " CURSOR LOCAL FAST_FORWARD FOR" + nl + pr.requete
      cas d = "psql"
        retourner "DECLARE " + pr.curseur + " CURSOR FOR (" + pr.requete + ")"
      fincas
      retourner pr.curseur + " CURSOR FOR " + pr.requete
    finsi
    locale vs = sisinon(pr.variables = nul, "", pr.variables)
    si d = "tsql"
      retourner "DECLARE " + BL_CONVERTIR_TEXTE(vs, nd.dial_src, d)
    finsi
    && une déclaration par variable
    locale ls = {}
    pour chaque m dans BL_MORCEAUX(vs)
      locale x = rogner(remplacertexte(remplacertexte(m, "@", ""), ":", ""))
      si d = "psql"
        inserer(ls, "DECLARE VARIABLE " + majuscule(gauche(x, max(1, position(" ", x + " ") - 1))) + souschaine(x, position(" ", x + " ")))
      sinon
        inserer(ls, x)
      finsi
    suivant
    retourner joindre(ls, ";" + car(10))
  cas g = "TRANSACTION"
    locale a = sisinon(pr.action = nul, "BEGIN", pr.action)
    faire cas
    cas d = "tsql"
      retourner sisinon(a = "BEGIN", "BEGIN TRANSACTION", sisinon(a = "SAVE", "SAVE TRANSACTION sp", a + " TRANSACTION"))
    cas d = "psql"
      retourner sisinon(a = "BEGIN", "-- transaction : gérée par l'appelant (PSQL)", sisinon(a = "ROLLBACK", "-- annulation : lever une exception (PSQL)", "-- " + a))
    fincas
    retourner sisinon(a = "BEGIN", "BEGIN TRANSACTION", a)
  cas g = "RETURN"
    locale v = sisinon(pr.valeur = nul, "", pr.valeur)
    si v = "SUSPEND" et d = "psql"
      retourner "SUSPEND"
    finsi
    si v = "SUSPEND"
      retourner "-- SUSPEND (Firebird : renvoie une ligne ; à remplacer par un SELECT ou un INSERT dans une table de résultats)"
    finsi
    si d = "psql"
      retourner "EXIT"
    finsi
    retourner "RETURN" + sisinon(v = "" ou v = "SUSPEND" ou v = "EXIT", "", " " + v)
  cas g = "RAISE"
    locale m = BL_MESSAGE(pr.message)
    faire cas
    cas d = "tsql"
      retourner "THROW 50001, " + m + ", 1"
    cas d = "psql"
      retourner "EXCEPTION E_STUDIO " + m
    fincas
    retourner "RAISE EXCEPTION " + m
  cas g = "TABLE"
    si pr.variable = vrai et d = "tsql"
      retourner "DECLARE " + pr.nom + " TABLE (" + sisinon(pr.colonnes = nul, "", pr.colonnes) + ")"
    finsi
    si pr.requete <> nul et pr.requete <> ""
      retourner "CREATE TABLE " + remplacertexte(sisinon(pr.nom = nul, "t", pr.nom), "@", "") + " AS" + nl + pr.requete
    finsi
    retourner sisinon(d = "psql", "CREATE GLOBAL TEMPORARY TABLE ", "CREATE TABLE ") + remplacertexte(sisinon(pr.nom = nul, "t", pr.nom), "@", "") + ;
              " (" + sisinon(pr.colonnes = nul ou pr.colonnes = "", "id INTEGER", pr.colonnes) + ")"
  cas g = "VIEW"
    retourner sisinon(d = "pgsql", "CREATE OR REPLACE VIEW ", "CREATE OR ALTER VIEW ") + sisinon(pr.nom = nul, "v", pr.nom) + " AS" + nl + sisinon(pr.requete = nul, "SELECT 1", pr.requete)
  cas g = "MATVIEW"
    si d = "tsql"
      retourner "-- vue indexée (équivalent SQL Server d'une vue matérialisée)" + car(10) + "CREATE VIEW " + sisinon(pr.nom = nul, "v", pr.nom) + ;
                " WITH SCHEMABINDING AS" + nl + sisinon(pr.requete = nul, "SELECT 1", pr.requete)
    finsi
    si d = "psql"
      retourner "-- Firebird n'a pas de vue matérialisée : table alimentée par la requête" + car(10) + "CREATE TABLE " + sisinon(pr.nom = nul, "v", pr.nom) + ;
                " AS" + nl + sisinon(pr.requete = nul, "SELECT 1", pr.requete)
    finsi
    retourner "CREATE TABLE " + sisinon(pr.nom = nul, "v", pr.nom) + " AS" + nl + sisinon(pr.requete = nul, "SELECT 1", pr.requete)
  cas g = "CSV" ou g = "JSON" ou g = "XML"
    retourner BL_GABARIT_FICHIER(nd, d)
  cas g = "REST"
    locale u = sisinon(pr.url = nul, "https://…", pr.url)
    locale m = sisinon(pr.methode = nul ou pr.methode = "", "GET", majuscule(pr.methode))
    faire cas
    cas d = "tsql"
      retourner "EXEC sp_invoke_external_rest_endpoint @url = N'" + u + "', @method = '" + m + "'"
    cas d = "pgsql" et m = "GET"
      retourner "SELECT * FROM read_json_auto('" + u + "')"
    fincas
    retourner "REST " + m + " '" + u + "'"
  cas g = "EMAIL"
    locale dst = sisinon(pr.destinataires = nul, "", pr.destinataires)
    locale suj = sisinon(pr.sujet = nul, "", pr.sujet)
    si d = "tsql"
      retourner "EXEC msdb.dbo.sp_send_dbmail @recipients = '" + dst + "', @subject = N'" + remplacertexte(suj, "'", "''") + "'"
    finsi
    retourner "EMAIL TO '" + dst + "' SUBJECT '" + remplacertexte(suj, "'", "''") + "'"
  cas g = "FTP"
    locale ch = sisinon(pr.chemin = nul, "", pr.chemin)
    si d = "tsql"
      retourner "EXEC xp_cmdshell '" + sisinon(contient(ch, "ftp"), ch, "curl -T " + ch + " ftp://" + sisinon(pr.serveur = nul, "serveur", pr.serveur) + "/") + "'"
    finsi
    retourner "FTP " + sisinon(pr.sens = "import", "GET", "PUT") + " '" + ch + "'" + sisinon(pr.serveur = nul ou pr.serveur = "", "", " ON '" + pr.serveur + "'")
  fincas
retourner nul

fonction BL_MESSAGE(m)
  && message d'erreur : la première chaîne du texte (THROW 50001, 'x', 1 -> 'x'), sinon le texte entre quotes
  si m = nul ou rogner(m) = ""
    retourner "'Erreur'"
  finsi
  locale p = position("'", m)
  si p > 0
    locale reste = souschaine(m, p + 1)
    locale q = position("'", reste)
    tantque q > 0 et souschaine(reste, q + 1, 1) = "'"
      q = q + 1 + position("'", souschaine(reste, q + 2))
    fintantque
    si q > 0
      retourner "'" + gauche(reste, q - 1) + "'"
    finsi
  finsi
retourner SQLTEXTE(rogner(m))

fonction BL_GABARIT_FICHIER(nd, d)
  locale pr = nd.props
  locale g = nd.genre
  locale ch = sisinon(pr.chemin = nul ou pr.chemin = "", minuscule(sisinon(pr.objet = nul ou pr.objet = "", "export", pr.objet)) + "." + minuscule(g), pr.chemin)
  locale obj = sisinon(pr.objet = nul ou pr.objet = "", "resultat", pr.objet)
  locale imp = pr.sens = "import"
  faire cas
  cas d = "pgsql"
    si imp
      retourner "INSERT INTO " + obj + " SELECT * FROM " + sisinon(g = "JSON", "read_json_auto", "read_csv_auto") + "('" + ch + "')"
    finsi
    retourner "COPY " + obj + " TO '" + ch + "' (FORMAT " + sisinon(g = "JSON", "json", "csv, HEADER") + ")"
  cas d = "tsql"
    faire cas
    cas g = "CSV" et imp
      retourner "BULK INSERT " + obj + " FROM '" + ch + "' WITH (FORMAT = 'CSV', FIRSTROW = 2)"
    cas g = "CSV"
      retourner "EXEC xp_cmdshell 'bcp " + obj + " out " + ch + " -c -t; -T'"
    cas g = "JSON" et imp
      retourner "INSERT INTO " + obj + " SELECT * FROM OPENJSON((SELECT BulkColumn FROM OPENROWSET(BULK '" + ch + "', SINGLE_CLOB) AS j))"
    cas g = "JSON"
      retourner "SELECT * FROM " + obj + " FOR JSON PATH"
    cas g = "XML" et imp
      retourner "INSERT INTO " + obj + " SELECT * FROM OPENXML(@doc, '/racine/ligne', 2)"
    fincas
    retourner "SELECT * FROM " + obj + " FOR XML PATH('ligne'), ROOT('racine')"
  fincas
retourner g + sisinon(imp, " IMPORT ", " EXPORT ") + obj + sisinon(imp, " FROM '", " TO '") + ch + "'"

fonction BL_VAR(v, d, dans_sql)
  && nom de variable selon le dialecte : @x (T-SQL), X ou :X (PSQL), x (PL/pgSQL)
  locale n = remplacertexte(remplacertexte(chaine(v), "@", ""), ":", "")
  faire cas
  cas d = "tsql"
    retourner "@" + n
  cas d = "psql"
    retourner sisinon(dans_sql, ":" + majuscule(n), majuscule(n))
  fincas
retourner n

fonction BL_CONVERTIR_TEXTE(t, de, vers)
  && conversion légère d'un fragment entre dialectes (variables, fonctions courantes)
  globale bl_vars_courantes
  si t = nul ou de = nul ou vers = nul ou de = vers
    retourner sisinon(t = nul, "", t)
  finsi
  locale toks = BL_JETONS(t)
  si #toks = 0
    retourner t
  finsi
  pour chaque tk dans toks
    si tk.k = "V"
      locale n = remplacertexte(remplacertexte(tk.o, "@", ""), ":", "")
      si commencepar(tk.o, "@@")
        locale u = majuscule(n)
        tk.o = sisinon(u = "ROWCOUNT", sisinon(vers = "psql", "ROW_COUNT", "ROW_COUNT()"), sisinon(u = "ERROR", "SQLCODE", ;
               sisinon(u = "FETCH_STATUS", "ROW_COUNT", sisinon(u = "TRANCOUNT", "1", n))))
      sinon
        tk.o = BL_VAR(n, vers, vrai)
      finsi
    sinonsi tk.k = "W" et bl_vars_courantes <> nul et bl_vars_courantes[tk.u] <> nul et de = "psql"
      && PSQL : variable écrite sans « : » (expressions, affectations)
      tk.o = BL_VAR(tk.o, vers, vrai)
    sinonsi tk.k = "W"
      faire cas
      cas tk.u = "ISNULL" et vers <> "tsql"
        tk.o = "COALESCE"
      cas tk.u = "GETDATE" ou tk.u = "SYSDATETIME"
        tk.o = sisinon(vers = "tsql", tk.o, "CURRENT_TIMESTAMP")
      cas tk.u = "LEN" et vers <> "tsql"
        tk.o = sisinon(vers = "psql", "CHAR_LENGTH", "length")
      fincas
    finsi
  suivant
  locale r = BL_TXT_FORMATE(toks, 1, #toks)
  && GETDATE() -> CURRENT_TIMESTAMP (sans parenthèses)
  r = remplacertexte(r, "CURRENT_TIMESTAMP()", "CURRENT_TIMESTAMP")
retourner r

&&
&& Édition du modèle (graphe -> SQL)
&&

fonction BL_NOUVEAU(genre_, dial)
  && bloc vierge venu de la palette, avec des paramètres d'exemple
  locale nd = {genre = genre_, props = {}, sql = "", comm = {}, modifie = vrai, dial_src = dial}
  locale pr = nd.props
  faire cas
  cas genre_ = "SELECT"
    pr.colonnes = "*"
    pr.from = "TABLE_SOURCE"
    pr.where = ""
  cas genre_ = "INSERT" ou genre_ = "UPSERT"
    pr.cible = "TABLE_CIBLE"
    pr.colonnes = "ID, LIBELLE"
    pr.source = "VALUES (1, 'exemple')"
    pr.cle = "ID"
  cas genre_ = "UPDATE"
    pr.cible = "TABLE_CIBLE"
    pr.set = "LIBELLE = 'nouveau'"
    pr.where = "ID = 1"
  cas genre_ = "DELETE"
    pr.cible = "TABLE_CIBLE"
    pr.where = "ID = 1"
  cas genre_ = "MERGE"
    pr.cible = "TABLE_CIBLE"
    pr.source = "TABLE_SOURCE s"
    pr.on = "TABLE_CIBLE.ID = s.ID"
    pr.actions = "WHEN MATCHED THEN UPDATE SET LIBELLE = s.LIBELLE WHEN NOT MATCHED THEN INSERT (ID, LIBELLE) VALUES (s.ID, s.LIBELLE)"
  cas genre_ = "IF"
    pr.condition = "1 = 1"
    nd.alors = {}
    nd.sinon = {}
  cas genre_ = "CASE"
    nd.branches = {{condition = "@x = 1", corps = {}}, {condition = "@x = 2", corps = {}}}
    nd.sinon = {}
  cas genre_ = "TRY"
    nd.essai = {}
    nd.capture = {}
  cas genre_ = "WHILE"
    pr.condition = "@i < 10"
    nd.corps = {}
  cas genre_ = "FOR"
    pr.variable = "i"
    pr.debut = "1"
    pr.fin = "10"
    nd.corps = {}
  cas genre_ = "FOREACH"
    pr.requete = "SELECT ID FROM TABLE_SOURCE"
    pr.variables = sisinon(dial = "tsql", "@id", ":ID")
    nd.corps = {}
  cas genre_ = "CURSOR"
    pr.curseur = "cur"
    pr.requete = "SELECT ID FROM TABLE_SOURCE"
    pr.variables = sisinon(dial = "tsql", "@id", ":ID")
    pr.condition = "@@FETCH_STATUS = 0"
    pr.complet = vrai
    nd.corps = {}
  cas genre_ = "CALL_PROC"
    pr.procedure = "PROCEDURE_A_APPELER"
    pr.arguments = ""
  cas genre_ = "CALL_FUNC"
    pr.variable = "resultat"
    pr.fonction = "FONCTION_A_APPELER"
    pr.arguments = ""
  cas genre_ = "TABLE"
    pr.nom = "TABLE_TRAVAIL"
    pr.colonnes = "ID INTEGER, LIBELLE VARCHAR(100)"
  cas genre_ = "VIEW" ou genre_ = "MATVIEW"
    pr.nom = "V_NOUVELLE"
    pr.requete = "SELECT * FROM TABLE_SOURCE"
  cas genre_ = "CSV" ou genre_ = "JSON" ou genre_ = "XML"
    pr.sens = "export"
    pr.objet = "TABLE_SOURCE"
    pr.chemin = "export." + minuscule(genre_)
  cas genre_ = "REST"
    pr.methode = "GET"
    pr.url = "https://api.exemple.test/v1/ressource"
  cas genre_ = "EMAIL"
    pr.destinataires = "equipe@exemple.test"
    pr.sujet = "Notification"
  cas genre_ = "FTP"
    pr.sens = "export"
    pr.chemin = "/depot/export.csv"
    pr.serveur = "ftp.exemple.test"
  cas genre_ = "DECLARE"
    pr.variables = sisinon(dial = "tsql", "@x INT = 0", "X INTEGER = 0")
  cas genre_ = "SET"
    pr.variable = "x"
    pr.valeur = "1"
  cas genre_ = "TRANSACTION"
    pr.action = "BEGIN"
  cas genre_ = "RETURN"
    pr.valeur = ""
  cas genre_ = "RAISE"
    pr.message = "'Erreur métier'"
  cas genre_ = "SQL"
    nd.sql = "-- instruction SQL libre"
    nd.modifie = faux
  fincas
retourner nd

fonction BL_PARENT_LISTE(M, id)
  locale e = M.index[chaine(id)]
retourner e

procedure BL_INSERER_APRES(M, ref_id, nd)
  && ajoute un bloc après le bloc de référence (ou à la fin du corps)
  locale e = sisinon(ref_id = nul, nul, M.index[chaine(ref_id)])
  si e = nul
    inserer(M.corps, nd)
  sinon
    && dans un bloc composé sélectionné : à la fin de sa première sous-liste
    si BL_COMPOSE(e.noeud) et nd <> nul
      locale sl = BL_SOUS_LISTES(e.noeud)
      si #sl > 0
        inserer(sl[1].liste, nd)
        BL_NUMEROTER(M)
        retourner
      finsi
    finsi
    inserer(e.liste, nd, e.pos + 1)
  finsi
  BL_NUMEROTER(M)
retourner

procedure BL_SUPPRIMER(M, id)
  locale e = M.index[chaine(id)]
  si e <> nul
    retirer(e.liste, e.pos)
    BL_NUMEROTER(M)
  finsi
retourner

procedure BL_DEPLACER(M, id, sens)
  && sens -1 : monter, +1 : descendre (dans la même liste)
  locale e = M.index[chaine(id)]
  si e = nul
    retourner
  finsi
  locale j = e.pos + sens
  si j < 1 ou j > #e.liste
    retourner
  finsi
  locale x = e.liste[e.pos]
  e.liste[e.pos] = e.liste[j]
  e.liste[j] = x
  BL_NUMEROTER(M)
retourner

procedure BL_DEPLACER_VERS(M, id, cible_id, apres)
  && glisser-déposer : retire le bloc et l'insère avant / après la cible
  si id = cible_id
    retourner
  finsi
  locale e = M.index[chaine(id)]
  locale c = M.index[chaine(cible_id)]
  si e = nul ou c = nul
    retourner
  finsi
  && on ne dépose pas un bloc dans sa propre descendance
  locale p = c.parent
  tantque p <> nul
    si p.id = id
      retourner
    finsi
    locale ep = M.index[chaine(p.id)]
    p = sisinon(ep = nul, nul, ep.parent)
  fintantque
  locale nd = e.noeud
  retirer(e.liste, e.pos)
  BL_NUMEROTER(M)
  c = M.index[chaine(cible_id)]
  inserer(c.liste, nd, c.pos + sisinon(apres, 1, 0))
  BL_NUMEROTER(M)
retourner

procedure BL_DUPLIQUER(M, id)
  locale e = M.index[chaine(id)]
  si e = nul
    retourner
  finsi
  locale copie = dejson(json(e.noeud))
  BL_RECLE(copie)
  inserer(e.liste, copie, e.pos + 1)
  BL_NUMEROTER(M)
retourner

procedure BL_RECLE(nd)
  && dejson met les clefs en majuscules : les accès par nom restent valables (insensibles à la casse)
retourner
