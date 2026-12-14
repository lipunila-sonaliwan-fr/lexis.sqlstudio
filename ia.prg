&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : assistant (IA).
&&
&& Moteur intégré, toujours disponible et déterministe : il lit les blocs, les liens et les
&& constats, et rédige en français — explication pas à pas, documentation, dépendances cachées,
&& code mort, optimisations, schéma fonctionnel, réponses aux questions courantes, et génération
&& d'une procédure complète à partir d'une description métier (gabarits adaptés aux tables du
&& projet : noms, colonnes, clés).
&& Avec un modèle (menu IA › Moteur…) : les faits du moteur intégré et le code sont donnés au
&& modèle, qui rédige la réponse — modèle local GGUF (paquet llm, rien ne quitte le poste) ou
&& serveur compatible OpenAI (Ollama, llama.cpp, LM Studio, mlx_lm.server… ; la clé éventuelle est
&& lue dans une variable d'environnement, jamais enregistrée). En cas d'échec, la réponse du
&& moteur intégré est donnée.

fonction IA_AIDE_OBJET()
retourner "### Assistant" + car(10) + car(10) + ;
  "- **Expliquer** : ce que fait l'objet, étape par étape, et les données qu'il touche" + car(10) + ;
  "- **Documenter** : une fiche Markdown complète (signature, règles, erreurs, dépendances)" + car(10) + ;
  "- **Dépendances cachées** : SQL dynamique, déclencheurs implicites, noms dans des chaînes" + car(10) + ;
  "- **Code mort** : instructions inaccessibles, conditions constantes, variables inutiles, objets inutilisés" + car(10) + ;
  "- **Optimiser** : boucles ligne à ligne, SELECT *, filtres non indexables, transactions…" + car(10) + ;
  "- **Expliquer le bloc** : le bloc sélectionné dans la vue graphique" + car(10) + car(10) + ;
  "Ou posez une question : *qui appelle cet objet ?*, *quelles tables sont écrites ?*, *quel est l'impact d'une modification ?*"

&&
&& Moteur de langage (facultatif)
&&

fonction IA_MOTEUR()
retourner sisinon(REG.ia_moteur = nul ou REG.ia_moteur = "", "regles", REG.ia_moteur)

fonction IA_LIBELLE_MOTEUR()
  locale m = IA_MOTEUR()
  faire cas
  cas m = "local"
    retourner "modèle local " + fichier.nom(sisinon(REG.ia_modele = nul, "", REG.ia_modele))
  cas m = "http"
    retourner "serveur " + sisinon(REG.ia_nom = nul, "", REG.ia_nom)
  fincas
retourner "moteur intégré (règles)"

fonction IA_SYSTEME()
retourner "Tu es un architecte SQL senior (SQL Server, Firebird, DuckDB). Tu réponds en français, de façon structurée " + ;
          "et concrète, en Markdown, à partir des faits et du code fournis, sans inventer d'objets ni de chiffres."

fonction IA_LLM(prompt)
  locale m = IA_MOTEUR()
  si m = "local"
    globale ia_modele_charge
    globale ia_modele_chemin
    si ia_modele_charge = nul ou ia_modele_chemin <> REG.ia_modele
      STATUT("Chargement du modèle " + fichier.nom(REG.ia_modele) + "…")
      ia_modele_charge = paquet("llm").charger(REG.ia_modele)
      ia_modele_chemin = REG.ia_modele
    finsi
    locale c = ia_modele_charge:conversation({systeme = IA_SYSTEME(), contexte = 8192, maxtokens = 1200})
    locale rep = c:demander(prompt)
    si chaine(rep.arret) = "interrompu"
      erreur "rédaction interrompue"
    finsi
    retourner chaine(rep.texte)
  finsi
  && serveur compatible OpenAI : JSON construit à la main (clefs en minuscules)
  locale corps = "{" + car(34) + "model" + car(34) + ":" + json(chaine(REG.ia_nom)) + "," + car(34) + "temperature" + car(34) + ":0.2," + ;
                 car(34) + "messages" + car(34) + ":[{" + car(34) + "role" + car(34) + ":" + car(34) + "system" + car(34) + "," + ;
                 car(34) + "content" + car(34) + ":" + json(IA_SYSTEME()) + "},{" + car(34) + "role" + car(34) + ":" + car(34) + "user" + car(34) + ;
                 "," + car(34) + "content" + car(34) + ":" + json(prompt) + "}]}"
  locale h = {}
  h["Content-Type"] = "application/json"
  si REG.ia_cle_env <> nul et REG.ia_cle_env <> ""
    locale cle = systeme.env(REG.ia_cle_env)
    si cle <> nul et cle <> ""
      h["Authorization"] = "Bearer " + cle
    finsi
  finsi
  locale r = http.requete{methode = "POST", url = REG.ia_url, entetes = h, corps = corps, delai = 300}
  si r.statut < 200 ou r.statut >= 300
    erreur "HTTP " + r.statut + " : " + gauche(r.corps, 300)
  finsi
  locale j = dejson(r.corps)
retourner j.choices[1].message.content

procedure IA_ARRETER()
  && interrompt la rédaction du modèle local en cours (la réponse du moteur intégré est alors donnée) ;
  && la fermeture de l'application le fait aussi d'elle-même
  si IA_MOTEUR() = "local"
    paquet("llm").interrompre()
    STATUT("Rédaction interrompue.")
  sinon
    STATUT(sisinon(IA_MOTEUR() = "http", "Un serveur distant ne peut pas être interrompu d'ici.", "Le moteur intégré n'a rien à interrompre."))
  finsi
retourner

fonction IA_REDIGER(consigne, faits, code)
  && faits du moteur intégré, reformulés par le modèle s'il y en a un
  si IA_MOTEUR() = "regles"
    retourner faits
  finsi
  essayer
    locale p = consigne + car(10) + car(10) + "Faits établis par l'analyse (fiables) :" + car(10) + faits
    si code <> nul et code <> ""
      p = p + car(10) + car(10) + "Code :" + car(10) + "```sql" + car(10) + gauche(code, 12000) + car(10) + "```"
    finsi
    STATUT("Rédaction par " + IA_LIBELLE_MOTEUR() + "…")
    locale r = IA_LLM(p)
    retourner r + car(10) + car(10) + "*Rédigé par " + IA_LIBELLE_MOTEUR() + " à partir de l'analyse.*"
  capturer e
    retourner faits + car(10) + car(10) + "*(modèle indisponible : " + COURT(chaine(e), 160) + " ; réponse du moteur intégré)*"
  finessayer
retourner faits

&&
&& Phrases : un bloc en français
&&

fonction IA_PHRASE(nd)
  locale pr = nd.props
  locale g = nd.genre
  faire cas
  cas g = "SELECT"
    locale src = BL_TABLES_SOURCES(pr.from)
    locale t = sisinon(src = "", "calcule " + COURT(pr.colonnes, 60), "lit " + IA_LISTE(src))
    si pr.where <> nul et pr.where <> ""
      t = t + " (filtre : " + MDCODE(COURT(pr.where, 80)) + ")"
    finsi
    si pr.into <> nul et pr.into <> ""
      t = t + " et range le résultat dans " + MDCODE(pr.into)
    finsi
    si pr.groupby <> nul et pr.groupby <> ""
      t = t + ", regroupé par " + MDCODE(COURT(pr.groupby, 50))
    finsi
    retourner t
  cas g = "INSERT"
    retourner "ajoute des lignes dans **" + DERNIERE_PARTIE(pr.cible) + "**" + sisinon(pr.source <> nul et commencepar(majuscule(rogner(pr.source)), "SELECT"), ;
              " à partir de " + IA_LISTE(BL_TABLES_SOURCES(BL_FROM_DE(pr.source))), "")
  cas g = "UPDATE"
    retourner "met à jour **" + DERNIERE_PARTIE(pr.cible) + "** (" + MDCODE(COURT(pr.set, 70)) + ")" + sisinon(pr.where <> nul et pr.where <> "", " pour " + MDCODE(COURT(pr.where, 70)), " — toutes les lignes")
  cas g = "DELETE"
    retourner "supprime des lignes de **" + DERNIERE_PARTIE(pr.cible) + "**" + sisinon(pr.where <> nul et pr.where <> "", " où " + MDCODE(COURT(pr.where, 70)), " — toutes les lignes")
  cas g = "MERGE"
    retourner "fusionne " + MDCODE(COURT(pr.source, 50)) + " dans **" + DERNIERE_PARTIE(pr.cible) + "**"
  cas g = "UPSERT"
    retourner "insère ou met à jour **" + DERNIERE_PARTIE(pr.cible) + "**" + sisinon(pr.cle <> nul et pr.cle <> "", " (clé " + MDCODE(COURT(pr.cle, 40)) + ")", "")
  cas g = "IF"
    retourner "si " + MDCODE(COURT(pr.condition, 90)) + " :"
  cas g = "CASE"
    retourner "selon le cas (" + #nd.branches + " conditions) :"
  cas g = "WHILE"
    retourner "répète tant que " + MDCODE(COURT(pr.condition, 80)) + " :"
  cas g = "FOR"
    retourner "répète pour " + sisinon(pr.variable = nul, "i", pr.variable) + " de " + sisinon(pr.debut = nul, "?", pr.debut) + " à " + sisinon(pr.fin = nul, "?", pr.fin) + " :"
  cas g = "FOREACH" ou g = "CURSOR"
    locale src = BL_TABLES_SOURCES(BL_FROM_DE(pr.requete))
    retourner "pour chaque ligne" + sisinon(src = "", "", " de " + IA_LISTE(src)) + sisinon(g = "CURSOR", " (curseur, traitement ligne à ligne)", "") + " :"
  cas g = "TRY"
    retourner "exécute un bloc protégé :"
  cas g = "CALL_PROC"
    retourner "appelle la procédure **" + DERNIERE_PARTIE(pr.procedure) + "**" + sisinon(pr.arguments <> nul et pr.arguments <> "", " avec " + MDCODE(COURT(pr.arguments, 60)), "")
  cas g = "CALL_FUNC"
    retourner "calcule " + MDCODE(sisinon(pr.variable = nul, "?", pr.variable)) + " avec la fonction **" + DERNIERE_PARTIE(pr.fonction) + "**"
  cas g = "TRANSACTION"
    locale a = sisinon(pr.action = nul, "", pr.action)
    retourner sisinon(a = "BEGIN", "ouvre une transaction", sisinon(a = "COMMIT", "valide la transaction", sisinon(a = "ROLLBACK", "annule la transaction", "transaction " + a)))
  cas g = "RAISE"
    si (pr.message = nul ou rogner(pr.message) = "" ou pr.message = "Erreur relancée") et majuscule(rogner(sisinon(nd.sql = nul, "", nd.sql))) = "THROW"
      retourner "relance l'erreur d'origine"
    finsi
    retourner "lève l'erreur " + MDCODE(COURT(BL_MESSAGE(pr.message), 80))
  cas g = "RETURN"
    retourner sisinon(pr.valeur = "SUSPEND", "renvoie une ligne de résultat (SUSPEND)", "termine" + sisinon(pr.valeur <> nul et pr.valeur <> "", " en renvoyant " + MDCODE(pr.valeur), ""))
  cas g = "DECLARE"
    retourner "déclare " + MDCODE(COURT(pr.variables, 80))
  cas g = "SET"
    retourner sisinon(pr.option = vrai, "règle l'option " + MDCODE(pr.variable), "affecte " + MDCODE(COURT(pr.variable + " = " + sisinon(pr.valeur = nul, "", pr.valeur), 80)))
  cas g = "TABLE"
    retourner "crée la table de travail " + MDCODE(pr.nom)
  cas g = "VIEW" ou g = "MATVIEW"
    retourner "crée la vue " + MDCODE(pr.nom)
  cas g = "CSV" ou g = "JSON" ou g = "XML"
    retourner sisinon(pr.sens = "import", "importe ", "exporte ") + sisinon(pr.objet = nul ou pr.objet = "", "des données", "**" + pr.objet + "**") + " au format " + g + ;
              sisinon(pr.chemin <> nul et pr.chemin <> "", " (" + MDCODE(COURT(pr.chemin, 60)) + ")", "")
  cas g = "REST"
    retourner "appelle le service REST " + MDCODE(sisinon(pr.methode = nul, "", pr.methode + " ") + COURT(pr.url, 70))
  cas g = "EMAIL"
    retourner "envoie un courriel à " + MDCODE(sisinon(pr.destinataires = nul, "?", pr.destinataires)) + sisinon(pr.sujet <> nul et pr.sujet <> "", " (« " + pr.sujet + " »)", "")
  cas g = "FTP"
    retourner "transfère un fichier par FTP (" + MDCODE(COURT(pr.chemin, 60)) + ")"
  fincas
  si pr.dynamique = vrai
    retourner "exécute du **SQL dynamique** " + MDCODE(COURT(pr.texte, 70))
  finsi
retourner "exécute " + MDCODE(COURT(remplacertexte(sisinon(nd.sql = nul, "", nd.sql), car(10), " "), 90))

fonction IA_LISTE(csv)
  locale l = {}
  pour chaque x dans decouper(csv, ", ")
    si rogner(x) <> ""
      inserer(l, "**" + rogner(x) + "**")
    finsi
  suivant
retourner joindre(l, ", ")

procedure IA_ETAPES(liste, niv, L)
  locale k = 0
  pour chaque nd dans liste
    k += 1
    inserer(L, espace(niv * 2) + sisinon(niv = 0, chaine(k) + ". ", "- ") + IA_PHRASE(nd))
    si nd.genre = "IF"
      inserer(L, espace(niv * 2 + 2) + "- *alors* :")
      IA_ETAPES(nd.alors, niv + 2, L)
      si #nd.sinon > 0
        inserer(L, espace(niv * 2 + 2) + "- *sinon* :")
        IA_ETAPES(nd.sinon, niv + 2, L)
      finsi
    sinonsi nd.genre = "CASE"
      pour chaque b dans nd.branches
        inserer(L, espace(niv * 2 + 2) + "- *quand* " + MDCODE(COURT(b.condition, 70)) + " :")
        IA_ETAPES(b.corps, niv + 2, L)
      suivant
      si #nd.sinon > 0
        inserer(L, espace(niv * 2 + 2) + "- *sinon* :")
        IA_ETAPES(nd.sinon, niv + 2, L)
      finsi
    sinonsi nd.genre = "TRY"
      IA_ETAPES(nd.essai, niv + 1, L)
      inserer(L, espace(niv * 2 + 2) + "- *en cas d'erreur* :")
      IA_ETAPES(nd.capture, niv + 2, L)
    sinon
      pour chaque sl dans BL_SOUS_LISTES(nd)
        IA_ETAPES(sl.liste, niv + 1, L)
      suivant
    finsi
  suivant
retourner

&&
&& Faits sur un objet
&&

fonction IA_NOM_OBJET(id, M)
  locale nd = ST_NOEUD(id)
  si nd <> nul
    retourner nd.nom
  finsi
retourner sisinon(M = nul ou M.entete = nul, "ce script", M.entete.nom)

fonction IA_PRESENTATION(id, M)
  locale nd = ST_NOEUD(id)
  locale l = {}
  si nd <> nul
    inserer(l, "**" + nd.nom + "** est " + IA_ARTICLE(nd.genre) + " " + minuscule(GENRE_INFO(nd.genre).lib) + ;
               sisinon(nd.module = nul, "", " du module **" + nd.module + "**" + sisinon(nd.sousmodule = nul ou nd.sousmodule = "", "", " › " + nd.sousmodule)) + ;
               " (" + ED_NOM_DIALECTE(sisinon(nd.dialecte = nul, "tsql", nd.dialecte)) + ").")
  sinon
    inserer(l, "**" + IA_NOM_OBJET(id, M) + "** : brouillon (pas encore enregistré dans le projet).")
  finsi
  si M <> nul et M.entete <> nul
    locale ps = {}
    pour chaque p dans sisinon(M.entete.params = nul, {}, M.entete.params)
      inserer(ps, MDCODE(p.nom + " " + p.type) + sisinon(p.sortie, " (sortie)", ""))
    suivant
    pour chaque p dans sisinon(M.entete.sorties = nul, {}, M.entete.sorties)
      inserer(ps, MDCODE(p.nom + " " + p.type) + " (sortie)")
    suivant
    si #ps > 0
      inserer(l, "Paramètres : " + joindre(ps, ", ") + ".")
    finsi
  finsi
retourner joindre(l, " ")

fonction IA_ARTICLE(g)
  locale f = {VUE = vrai, FONCTION = vrai, PROCEDURE = vrai, TABLE = vrai, API = faux, VUE_MAT = vrai, SEQUENCE = vrai}
retourner sisinon(f[majuscule(sisinon(g = nul, "", g))] = vrai, "une", "un")

fonction IA_DONNEES(id)
  && {lit, ecrit, appelle, appelants, es}
  locale r = {lit = {}, ecrit = {}, appelle = {}, appelants = {}, es = {}, cachees = {}}
  si id = nul
    retourner r
  finsi
  pour chaque l dans ST_SORTANTS(id)
    locale c = ST_NOEUD(l.vers)
    si c <> nul
      locale n = c.nom
      faire cas
      cas l.nature = "SELECT"
        r.lit[n] = vrai
      cas l.nature = "EXEC" ou l.nature = "APPEL" ou l.nature = "DECLENCHEUR"
        r.appelle[n] = l.nature
      cas l.nature = "ES"
        r.es[n] = vrai
      cas l.nature <> "FK"
        r.ecrit[n] = l.nature
      fincas
      si l.cachee
        r.cachees[n] = l.nature
      finsi
    finsi
  suivant
  pour chaque l dans ST_ENTRANTS(id)
    locale c = ST_NOEUD(l.de)
    si c <> nul et l.nature <> "FK"
      r.appelants[c.nom] = l.nature
    finsi
  suivant
retourner r

fonction IA_NOMS(t)
  locale l = clefs(t)
  trier(l)
  locale r = {}
  pour chaque x dans l
    inserer(r, "**" + x + "**")
  suivant
retourner sisinon(#r = 0, "—", joindre(r, ", "))

fonction IA_CONSTATS(id)
  si id = nul
    retourner {}
  finsi
retourner requete("select genre, niveau, message, detail from constats where noeud = ? order by niveau, genre", id)

&&
&& Actions
&&

fonction IA_EXPLIQUER(id, M)
  locale L = {IA_PRESENTATION(id, M), ""}
  si M <> nul et #M.corps > 0
    inserer(L, "#### Ce qu'il fait, étape par étape")
    IA_ETAPES(M.corps, 0, L)
    inserer(L, "")
  finsi
  locale d = IA_DONNEES(id)
  inserer(L, "#### Données et dépendances")
  inserer(L, "- **Lit** : " + IA_NOMS(d.lit))
  inserer(L, "- **Écrit** : " + IA_NOMS(d.ecrit))
  inserer(L, "- **Appelle** : " + IA_NOMS(d.appelle))
  inserer(L, "- **Est utilisé par** : " + IA_NOMS(d.appelants))
  si nbelements(d.es) > 0
    inserer(L, "- **Échanges (fichiers, services)** : " + IA_NOMS(d.es))
  finsi
  locale nd = ST_NOEUD(id)
  si M <> nul
    inserer(L, "")
    inserer(L, "Complexité cyclomatique : **" + (1 + BL_COMPLEXITE(M.corps)) + "** · " + BL_NB_BLOCS(M.corps) + " blocs" + ;
               sisinon(nd <> nul et nd.lignes_code <> nul, " · " + nd.lignes_code + " lignes", "") + ".")
  finsi
  locale cs = IA_CONSTATS(id)
  si #cs > 0
    inserer(L, "")
    inserer(L, "#### Points d'attention")
    pour chaque c dans cs
      inserer(L, "- " + c.message + sisinon(c.detail = nul ou c.detail = "", "", " — " + MDCODE(COURT(c.detail, 100))))
    suivant
  finsi
  locale faits = joindre(L, car(10))
retourner IA_REDIGER("Explique à un développeur ce que fait cet objet SQL, étape par étape, puis ses effets sur les données.", faits, IA_CODE(id, M))

fonction IA_CODE(id, M)
  si M <> nul
    essayer
      retourner BL_GENERER(M, M.dialecte)
    capturer e
    finessayer
  finsi
retourner sisinon(id = nul, "", ST_DEFINITION(id))

fonction IA_DOCUMENTER(id, M)
  locale nd = ST_NOEUD(id)
  locale nom = IA_NOM_OBJET(id, M)
  locale L = {"# " + nom, "", "> " + IA_PRESENTATION(id, M), ""}
  si M <> nul et M.entete <> nul
    inserer(L, "## Signature")
    inserer(L, "")
    inserer(L, "| Paramètre | Type | Sens | Défaut |")
    inserer(L, "| --- | --- | --- | --- |")
    pour chaque p dans sisinon(M.entete.params = nul, {}, M.entete.params)
      inserer(L, "| " + p.nom + " | " + p.type + " | " + sisinon(p.sortie, "sortie", "entrée") + " | " + sisinon(p.defaut = nul ou p.defaut = "", "-", p.defaut) + " |")
    suivant
    pour chaque p dans sisinon(M.entete.sorties = nul, {}, M.entete.sorties)
      inserer(L, "| " + p.nom + " | " + p.type + " | sortie | - |")
    suivant
    inserer(L, "")
  finsi
  si nd <> nul et (nd.genre = "TABLE" ou nd.genre = "VUE" ou nd.genre = "VUE_MAT")
    locale cols = ST_COLONNES(id)
    si #cols > 0
      inserer(L, "## Colonnes")
      inserer(L, "")
      inserer(L, "| Colonne | Type | Clé | Nullable |")
      inserer(L, "| --- | --- | --- | --- |")
      pour chaque c dans cols
        inserer(L, "| " + c.nom + " | " + sisinon(c.type_ = nul, "", c.type_) + " | " + sisinon(c.pk, "PK", sisinon(c.fk_vers <> nul et c.fk_vers <> "", "FK → " + c.fk_vers, "")) + " | " + sisinon(c.nullable, "oui", "non") + " |")
      suivant
      inserer(L, "")
    finsi
  finsi
  si M <> nul et #M.corps > 0
    inserer(L, "## Description fonctionnelle")
    inserer(L, "")
    IA_ETAPES(M.corps, 0, L)
    inserer(L, "")
    && règles métier : conditions et erreurs levées
    locale regles = {}
    IA_REGLES(M.corps, regles)
    si #regles > 0
      inserer(L, "## Règles métier et contrôles")
      inserer(L, "")
      pour chaque r dans regles
        inserer(L, "- " + r)
      suivant
      inserer(L, "")
    finsi
  finsi
  locale d = IA_DONNEES(id)
  inserer(L, "## Données")
  inserer(L, "")
  inserer(L, "- **Lues** : " + IA_NOMS(d.lit))
  inserer(L, "- **Écrites** : " + IA_NOMS(d.ecrit))
  inserer(L, "")
  inserer(L, "## Dépendances")
  inserer(L, "")
  inserer(L, "- **Amont (utilisé par)** : " + IA_NOMS(d.appelants))
  inserer(L, "- **Aval (appelle)** : " + IA_NOMS(d.appelle))
  si nbelements(d.cachees) > 0
    inserer(L, "- **Cachées** : " + IA_NOMS(d.cachees))
  finsi
  inserer(L, "")
  locale cs = IA_CONSTATS(id)
  si #cs > 0
    inserer(L, "## Points d'attention")
    inserer(L, "")
    pour chaque c dans cs
      inserer(L, "- " + c.message)
    suivant
    inserer(L, "")
  finsi
  inserer(L, "*Documentation générée par SQL Studio le " + date() + ".*")
  locale faits = joindre(L, car(10))
  si IA_MOTEUR() = "regles"
    retourner faits
  finsi
retourner IA_REDIGER("Rédige la documentation technique et fonctionnelle (Markdown, mêmes sections) de cet objet SQL.", faits, IA_CODE(id, M))

procedure IA_REGLES(liste, r)
  pour chaque nd dans liste
    si nd.genre = "IF"
      locale messages = {}
      pour chaque x dans nd.alors
        si x.genre = "RAISE"
          inserer(messages, BL_MESSAGE(x.props.message))
        finsi
      suivant
      si #messages > 0
        inserer(r, "Si " + MDCODE(COURT(nd.props.condition, 90)) + " : erreur " + joindre(messages, ", "))
      sinon
        inserer(r, "Condition " + MDCODE(COURT(nd.props.condition, 90)))
      finsi
    sinonsi nd.genre = "CASE"
      pour chaque b dans nd.branches
        inserer(r, "Cas " + MDCODE(COURT(b.condition, 90)))
      suivant
    sinonsi nd.genre = "TRY"
      inserer(r, "Traitement protégé : en cas d'erreur, " + sisinon(#nd.capture = 0, "rien (erreur ignorée !)", joindre(IA_PHRASES(nd.capture), " ; ")))
    finsi
    pour chaque sl dans BL_SOUS_LISTES(nd)
      IA_REGLES(sl.liste, r)
    suivant
  suivant
retourner

fonction IA_PHRASES(liste)
  locale r = {}
  pour chaque nd dans liste
    inserer(r, IA_PHRASE(nd))
  suivant
retourner r

fonction IA_CACHEES(id, M)
  locale L = {"Dépendances cachées de **" + IA_NOM_OBJET(id, M) + "** :", ""}
  locale n = 0
  pour chaque lk dans ST_SORTANTS(id)
    si lk.cachee
      locale c = ST_NOEUD(lk.vers)
      si c <> nul
        n += 1
        locale org = valeursql("select origine from liens where de = ? and vers = ? and nature = ? limit 1", lk.de, lk.vers, lk.nature)
        inserer(L, "- " + LIBELLE_NATURE(lk.nature) + " **" + c.nom + "** — " + sisinon(org = nul, "dépendance cachée", org) + ;
                   sisinon(org = "déclencheur implicite", " : l'écriture dans une table déclenche ce code", sisinon(org = "SQL dynamique", " : le nom n'apparaît que dans une chaîne exécutée", "")))
      finsi
    finsi
  suivant
  && SQL dynamique dans les blocs
  locale dyn = {}
  si M <> nul
    pour chaque k, e dans M.index
      si e.noeud.props.dynamique = vrai
        inserer(dyn, e.noeud)
      finsi
    suivant
  finsi
  si #dyn > 0
    inserer(L, "")
    inserer(L, "**SQL dynamique** (" + #dyn + " bloc(s)) : les objets lus ou écrits ne sont connus qu'à l'exécution ; " + ;
               "seuls les noms écrits en clair dans les chaînes sont détectés.")
    pour chaque x dans dyn
      inserer(L, "- " + MDCODE(COURT(sisinon(x.props.texte = nul, x.sql, x.props.texte), 100)))
    suivant
  finsi
  && déclencheurs portés par les tables écrites
  locale tr = {}
  pour chaque lk dans ST_SORTANTS(id)
    si lk.nature = "INSERT" ou lk.nature = "UPDATE" ou lk.nature = "DELETE" ou lk.nature = "MERGE"
      pour chaque l2 dans ST_ENTRANTS(lk.vers)
        si l2.nature = "DECLENCHEUR"
          locale t = ST_NOEUD(l2.de)
          si t <> nul
            tr[t.nom + " (sur " + ST_NOEUD(lk.vers).nom + ")"] = vrai
          finsi
        finsi
      suivant
    finsi
  suivant
  si nbelements(tr) > 0
    inserer(L, "")
    inserer(L, "**Déclencheurs exécutés implicitement** : " + IA_NOMS(tr))
  finsi
  si n = 0 et #dyn = 0 et nbelements(tr) = 0
    inserer(L, "Aucune dépendance cachée détectée : tous les objets utilisés sont cités explicitement dans le code.")
  finsi
retourner IA_REDIGER("Explique les dépendances cachées de cet objet et les risques associés.", joindre(L, car(10)), IA_CODE(id, M))

fonction IA_MORT(id, M)
  locale L = {"Code mort et objets inutilisés — **" + IA_NOM_OBJET(id, M) + "**", ""}
  locale morts = {}
  si M <> nul
    AN_MORT_LISTE(M.corps, morts)
    AN_VARIABLES_INUTILES(M, BL_JETONS(IA_CODE(id, M)), morts)
  finsi
  si #morts = 0
    inserer(L, "Aucun code mort détecté dans cet objet.")
  finsi
  pour chaque mm dans morts
    inserer(L, "- " + mm.message + sisinon(mm.detail = nul ou mm.detail = "", "", " — " + MDCODE(COURT(mm.detail, 90))))
  suivant
  pour chaque c dans IA_CONSTATS(id)
    si c.genre = "inutilisé" ou c.genre = "cycle"
      inserer(L, "- **" + c.genre + "** : " + c.message + sisinon(c.detail = nul ou c.detail = "", "", " — " + c.detail))
    finsi
  suivant
  locale nd = ST_NOEUD(id)
  si nd <> nul et nd.module <> nul
    locale ins = requete("select n.nom, n.genre from constats c join noeuds n on n.id = c.noeud where c.genre = 'inutilisé' and n.module = ? and n.id <> ? order by n.nom limit 25", nd.module, id)
    si #ins > 0
      inserer(L, "")
      inserer(L, "Autres objets inutilisés du module **" + nd.module + "** :")
      pour chaque r dans ins
        inserer(L, "- " + GENRE_INFO(r.genre).lib + " **" + r.nom + "**")
      suivant
    finsi
  finsi
retourner joindre(L, car(10))

fonction IA_OPTIMISER(id, M)
  locale L = {"Pistes d'optimisation — **" + IA_NOM_OBJET(id, M) + "**", ""}
  locale s = {}
  si M <> nul
    IA_OPTIM_LISTE(M.corps, s, faux)
  finsi
  locale nd = ST_NOEUD(id)
  si nd <> nul et nd.complexite <> nul et nd.complexite >= 15
    inserer(s, "Complexité " + nd.complexite + " : découper en sous-procédures (une par étape métier) faciliterait les tests et la maintenance.")
  finsi
  si #s = 0
    inserer(L, "Rien de notable : pas de boucle ligne à ligne, de SELECT *, ni de filtre non indexable détecté.")
  finsi
  locale vus = {}
  pour chaque x dans s
    si vus[x] = nul
      vus[x] = vrai
      inserer(L, "- " + x)
    finsi
  suivant
retourner IA_REDIGER("Propose des optimisations concrètes (performances, robustesse) pour cet objet SQL, avec du code si utile.", joindre(L, car(10)), IA_CODE(id, M))

procedure IA_OPTIM_LISTE(liste, s, dans_boucle)
  locale a_transaction = faux
  pour chaque nd dans liste
    locale g = nd.genre
    locale pr = nd.props
    locale U = majuscule(sisinon(nd.sql = nul, "", nd.sql))
    si (g = "SELECT" et pr.colonnes = "*") ou contient(U, "SELECT *")
      inserer(s, "**SELECT *** (" + BL_TITRE(nd) + ") : lister les colonnes utiles réduit les lectures et protège des évolutions de schéma.")
    finsi
    si dans_boucle et (g = "INSERT" ou g = "UPDATE" ou g = "DELETE" ou g = "SELECT" ou g = "MERGE")
      inserer(s, "**Traitement ligne à ligne** : " + BL_TITRE(nd) + " est exécuté à chaque tour de boucle ; une seule instruction ensembliste (INSERT … SELECT, UPDATE … FROM / MERGE) est en général bien plus rapide.")
    finsi
    si (g = "SELECT" ou g = "UPDATE" ou g = "DELETE") et pr.where <> nul
      locale w = majuscule(pr.where)
      si contient(w, "UPPER(") ou contient(w, "LOWER(") ou contient(w, "CONVERT(") ou contient(w, "CAST(") ou contient(w, "ISNULL(") ou contient(w, "COALESCE(") ou contient(w, "YEAR(") ou contient(w, "SUBSTRING(")
        inserer(s, "**Filtre non indexable** (" + MDCODE(COURT(pr.where, 60)) + ") : une fonction appliquée à une colonne empêche l'usage d'un index ; comparer la colonne brute à une valeur calculée.")
      finsi
      si contient(w, "LIKE '%")
        inserer(s, "**LIKE '%…'** : un motif qui commence par % parcourt toute la table ; envisager une recherche plein texte.")
      finsi
      si contient(w, "NOT IN (SELECT")
        inserer(s, "**NOT IN (SELECT …)** : piège des NULL et plan souvent médiocre ; préférer NOT EXISTS.")
      finsi
    finsi
    si (g = "UPDATE" ou g = "DELETE") et (pr.where = nul ou pr.where = "") et (pr.from = nul ou pr.from = "")
      inserer(s, "**" + g + " sans WHERE** sur " + DERNIERE_PARTIE(pr.cible) + " : toutes les lignes sont touchées — est-ce voulu ?")
    finsi
    si g = "CURSOR" ou g = "FOREACH"
      inserer(s, "**Curseur / parcours ligne à ligne** (" + BL_TITRE(nd) + ") : vérifier si une requête ensembliste peut le remplacer.")
    finsi
    si pr.dynamique = vrai et contient(sisinon(pr.texte = nul, "", pr.texte), "+")
      inserer(s, "**SQL dynamique concaténé** : risque d'injection et de recompilation ; utiliser sp_executesql (ou EXECUTE STATEMENT) avec paramètres.")
    finsi
    si g = "TRANSACTION" et pr.action = "BEGIN"
      a_transaction = vrai
    finsi
    si g = "TRY" et #nd.capture = 0
      inserer(s, "**Erreur avalée** : le bloc CATCH est vide, les erreurs sont silencieusement ignorées.")
    finsi
    pour chaque sl dans BL_SOUS_LISTES(nd)
      IA_OPTIM_LISTE(sl.liste, s, dans_boucle ou g = "WHILE" ou g = "FOR" ou g = "FOREACH" ou g = "CURSOR")
    suivant
  suivant
  si a_transaction
    locale protege = faux
    pour chaque nd dans liste
      si nd.genre = "TRY"
        protege = vrai
      finsi
    suivant
    && la transaction est elle-même dans un TRY si la liste est l'essai d'un TRY : on ne le sait pas ici
  finsi
retourner

fonction IA_SCHEMA_OBJET(id, M)
  locale L = {"Place de **" + IA_NOM_OBJET(id, M) + "** dans les processus métier", ""}
  locale n = 0
  pour chaque p dans AN_PROCESSUS()
    locale concerne = p.entree.id = id
    pour chaque r dans p.routines
      si r.id = id
        concerne = vrai
      finsi
    suivant
    si p.lit[IA_NOM_OBJET(id, M)] <> nul ou p.ecrit[IA_NOM_OBJET(id, M)] <> nul
      concerne = vrai
    finsi
    si concerne
      n += 1
      inserer(L, IA_PROCESSUS_TEXTE(p))
    finsi
  suivant
  si n = 0
    inserer(L, "Aucun point d'entrée (API, job, flux, connecteur) n'atteint cet objet.")
  finsi
retourner joindre(L, car(10))

fonction IA_PROCESSUS_TEXTE(p)
  locale noms = {}
  pour chaque r dans p.routines
    inserer(noms, r.nom)
  suivant
  locale t = "- **" + GENRE_INFO(p.entree.genre).lib + " " + p.entree.nom + "**"
  si #noms > 0
    t = t + " → " + joindre(noms, " → ")
  finsi
  t = t + car(10) + "  - lit : " + IA_NOMS(p.lit) + car(10) + "  - écrit : " + IA_NOMS(p.ecrit)
  si nbelements(p.fichiers) > 0
    t = t + car(10) + "  - échange : " + IA_NOMS(p.fichiers)
  finsi
retourner t

fonction IA_EXPLIQUER_BLOC(nd, M)
  locale t = BLOC_TYPE(nd.genre)
  locale L = {"**" + t.lib + "** (" + FAMILLE(t.fam).lib + ") — " + t.desc, "", "Ce bloc " + IA_PHRASE(nd) + "."}
  si BL_COMPOSE(nd)
    inserer(L, "")
    IA_ETAPES({nd}, 0, L)
  finsi
  locale refs = ED_REFERENCES_BLOC(nd)
  si #refs > 0
    inserer(L, "")
    inserer(L, "Objets du projet concernés : " + joindre(refs, ", ") + ".")
  finsi
  locale s = {}
  IA_OPTIM_LISTE({nd}, s, faux)
  si #s > 0
    inserer(L, "")
    pour chaque x dans s
      inserer(L, "- " + x)
    suivant
  finsi
  locale Wt = {lignes = {}, d = M.dialecte, source = M.dialecte}
  BL_GEN_NOEUD(Wt, nd, 0)
  inserer(L, "")
  inserer(L, "```sql")
  pour chaque ligne_ dans Wt.lignes
    inserer(L, ligne_)
  suivant
  inserer(L, "```")
retourner IA_REDIGER("Explique ce bloc de code SQL simplement.", joindre(L, car(10)), joindre(Wt.lignes, car(10)))

fonction IA_QUESTION(id, M, q)
  locale u = minuscule(q)
  locale d = IA_DONNEES(id)
  locale faits = ""
  faire cas
  cas contient(u, "qui appelle") ou contient(u, "appelant") ou contient(u, "utilise") ou contient(u, "amont")
    faits = "Utilisé par : " + IA_NOMS(d.appelants)
  cas contient(u, "table") ou contient(u, "lit") ou contient(u, "écrit") ou contient(u, "ecrit") ou contient(u, "donnée")
    faits = "Lit : " + IA_NOMS(d.lit) + car(10) + car(10) + "Écrit : " + IA_NOMS(d.ecrit)
  cas contient(u, "impact") ou contient(u, "modifi") ou contient(u, "risque") ou contient(u, "si je change")
    locale v = AN_VOISINAGE(id, 4)
    locale amont = {}
    pour chaque k, n dans v.niveaux
      si n < 0
        locale x = ST_NOEUD(valeur(k))
        si x <> nul
          amont[x.nom] = vrai
        finsi
      finsi
    suivant
    faits = "Une modification touche potentiellement " + nbelements(amont) + " objet(s) en amont (jusqu'à 4 niveaux) : " + IA_NOMS(amont)
  cas contient(u, "erreur") ou contient(u, "exception")
    locale r = {}
    si M <> nul
      IA_REGLES(M.corps, r)
    finsi
    faits = sisinon(#r = 0, "Aucune gestion d'erreur explicite.", "- " + joindre(r, car(10) + "- "))
  autrement
    faits = IA_EXPLIQUER(id, M)
    si IA_MOTEUR() <> "regles"
      retourner IA_REDIGER("Réponds à la question : " + q, faits, IA_CODE(id, M))
    finsi
    retourner faits
  fincas
retourner IA_REDIGER("Réponds à la question : " + q, faits, IA_CODE(id, M))

procedure IA_PANNEAU_ACTION(action, id)
  && depuis la carte : objet -> son éditeur, vue IA ; conteneur -> la fiche de droite
  locale nd = ST_NOEUD(id)
  si nd = nul
    retourner
  finsi
  si nd.a_code ou (non EST_CONTENEUR(nd.genre))
    ED_OUVRIR(id, nul)
    locale doc = ED_COURANT()
    si doc <> nul
      ED_IA(doc, action, nul)
    finsi
    retourner
  finsi
  W.fiche.valeur = MD(DOC_CONTENEUR(nd))
  STATUT("Documentation du " + minuscule(GENRE_INFO(nd.genre).lib) + " " + nd.nom + " dans la fiche de droite.")
retourner

&&
&& Génération d'une procédure à partir d'une description métier
&&

fonction IA_SANS_ACCENT(s)
  locale r = minuscule(s)
  pour chaque p dans {{"é", "e"}, {"è", "e"}, {"ê", "e"}, {"ë", "e"}, {"à", "a"}, {"â", "a"}, {"î", "i"}, {"ï", "i"}, {"ô", "o"}, {"ù", "u"}, {"û", "u"}, {"ç", "c"}}
    r = remplacertexte(r, p[1], p[2])
  suivant
retourner r

fonction IA_TABLE_POUR(mot)
  && table du projet qui correspond à un mot (« facture » -> FACTURE, FACTURES, T_FACTURE…)
  locale m = majuscule(IA_SANS_ACCENT(mot))
  locale meilleur = nul
  pour chaque k, nd dans STU.n
    si nd.genre = "TABLE"
      locale n = majuscule(nd.nom)
      si n = m ou n = m + "S" ou n = "T_" + m ou n = "TBL_" + m ou n = m + "_ENTETE"
        si meilleur = nul ou #n < #meilleur.nom
          meilleur = nd
        finsi
      finsi
    finsi
  suivant
retourner meilleur

fonction IA_TABLE_LIGNES(base_)
  && table des lignes d'une entité : LIGNE_FACTURE, FACTURE_LIGNE, LIGNES_COMMANDE…
  pour chaque k, nd dans STU.n
    si nd.genre = "TABLE"
      locale n = majuscule(nd.nom)
      si n = "LIGNE_" + base_ ou n = base_ + "_LIGNE" ou n = "LIGNES_" + base_ ou n = base_ + "_LIGNES" ou n = "DETAIL_" + base_
        retourner nd
      finsi
    finsi
  suivant
retourner nul

fonction IA_COLONNE(nd, candidats, defaut)
  && première colonne existante parmi les candidats (sinon le défaut)
  si nd = nul
    retourner defaut
  finsi
  locale cols = ST_COLONNES(nd.id)
  pour chaque c dans candidats
    pour chaque x dans cols
      si majuscule(x.nom) = c
        retourner x.nom
      finsi
    suivant
  suivant
retourner defaut

fonction IA_CLE(nd)
  si nd = nul
    retourner "ID"
  finsi
  pour chaque x dans ST_COLONNES(nd.id)
    si x.pk
      retourner x.nom
    finsi
  suivant
retourner IA_COLONNE(nd, {"ID", majuscule(nd.nom) + "_ID", "ID_" + majuscule(nd.nom), "CODE"}, "ID")

fonction IA_VERBE(u)
  locale t = {{"generation", "GENERER"}, {"generer", "GENERER"}, {"creation", "CREER"}, {"creer", "CREER"}, {"calcul", "CALCULER"}, ;
              {"validation", "VALIDER"}, {"valider", "VALIDER"}, {"mise a jour", "MAJ"}, {"suppression", "SUPPRIMER"}, {"supprimer", "SUPPRIMER"}, ;
              {"import", "IMPORTER"}, {"export", "EXPORTER"}, {"cloture", "CLOTURER"}, {"annulation", "ANNULER"}, {"emission", "EMETTRE"}, ;
              {"enregistrement", "ENREGISTRER"}, {"facturation", "FACTURER"}, {"relance", "RELANCER"}, {"purge", "PURGER"}, {"archivage", "ARCHIVER"}}
  pour chaque v dans t
    si contient(u, v[1])
      retourner v[2]
    finsi
  suivant
retourner "TRAITER"

fonction IA_GENERER_PROCEDURE(description, dial)
  && -> modèle de blocs (dans le dialecte demandé)
  si IA_MOTEUR() <> "regles"
    essayer
      locale M = IA_GENERER_LLM(description, dial)
      si M <> nul et #M.corps > 0
        retourner M
      finsi
    capturer e
      STATUT("Modèle indisponible (" + COURT(chaine(e), 80) + ") : génération par le moteur intégré.")
    finessayer
  finsi
  locale M = IA_GENERER_REGLES(description)
  si dial <> "tsql"
    && le modèle est construit en T-SQL, converti puis relu dans le dialecte cible
    M = BL_ANALYSER(BL_GENERER(M, dial), dial)
  finsi
  M.description = description
retourner M

fonction IA_MOTS_ENTITES(u)
  && mots porteurs d'entités : les noms de plus de 3 lettres hors mots outils
  locale outils = ENSEMBLE({"CREER", "UNE", "DES", "LES", "POUR", "AVEC", "SANS", "DANS", "PROCEDURE", "GENERATION", "CONTROLE", "VALIDATION", ;
                            "CALCUL", "MISE", "JOUR", "PUIS", "ENSUITE", "CHAQUE", "LIGNE", "LIGNES", "ENVOI", "ENVOYER", "EXPORT", "IMPORT", ;
                            "JOURNAL", "TRACE", "SELON", "ENTRE", "VERS", "PAR", "SUR", "QUI", "QUE", "DONT", "TOUTES", "TOUS", "NOUVELLE", "NOUVEAU"})
  locale r = {}
  locale cour = ""
  pour chaque c dans caracteres(majuscule(IA_SANS_ACCENT(u)) + " ")
    si (c >= "A" et c <= "Z") ou c = "_"
      cour = cour + c
    sinon
      si #cour >= 3 et outils[cour] = nul
        inserer(r, cour)
      finsi
      cour = ""
    finsi
  suivant
retourner r

fonction IA_GENERER_REGLES(description)
  locale u = IA_SANS_ACCENT(description)
  locale mots = IA_MOTS_ENTITES(description)
  && entité principale : le premier mot qui est une table du projet (sinon le premier nom)
  locale principale = nul
  locale nom_ent = ""
  pour chaque mot dans mots
    si principale = nul
      locale t = IA_TABLE_POUR(mot)
      si t <> nul
        principale = t
        nom_ent = majuscule(t.nom)
      finsi
    finsi
  suivant
  si nom_ent = ""
    nom_ent = sisinon(#mots > 0, mots[1], "OBJET")
  finsi
  locale verbe = IA_VERBE(u)
  locale nom_proc = "SP_" + verbe + "_" + nom_ent
  locale client = sisinon(contient(u, "client"), IA_TABLE_POUR("client"), nul)
  locale commande = sisinon(contient(u, "commande") ou contient(u, "facture"), IA_TABLE_POUR("commande"), nul)
  locale tva = sisinon(contient(u, "tva") ou contient(u, "taxe"), IA_TABLE_POUR("tva"), nul)
  si tva = nul et (contient(u, "tva") ou contient(u, "taxe"))
    tva = IA_TABLE_POUR("taux_tva")
  finsi
  locale journal = sisinon(contient(u, "journal") ou contient(u, "trace") ou contient(u, "historique") ou contient(u, "audit"), IA_TABLE_POUR("journal"), nul)
  locale corps_ = {}
  locale essai = {}
  locale params_ = {}
  locale decl = {"@" + minuscule(nom_ent) + "_id INT"}
  && paramètres : client et commande s'ils interviennent
  si contient(u, "client")
    inserer(params_, {nom = "@client_id", type = "INT", defaut = "", sortie = faux})
  finsi
  si contient(u, "commande") ou (contient(u, "facture") et commande <> nul)
    inserer(params_, {nom = "@commande_id", type = "INT", defaut = "", sortie = faux})
  finsi
  si contient(u, "tva")
    inserer(params_, {nom = "@code_tva", type = "VARCHAR(10)", defaut = "'NORMAL'", sortie = faux})
  finsi
  si #params_ = 0
    inserer(params_, {nom = "@" + minuscule(nom_ent) + "_id", type = "INT", defaut = "", sortie = faux})
  finsi
  inserer(params_, {nom = "@" + minuscule(nom_ent) + "_cree", type = "INT", defaut = "NULL", sortie = vrai})
  && contrôles
  si contient(u, "client")
    locale tc = sisinon(client = nul, "CLIENT", client.nom)
    locale actif = IA_COLONNE(client, {"ACTIF", "EST_ACTIF", "STATUT", "ETAT"}, "ACTIF")
    locale cond_actif = sisinon(majuscule(actif) = "STATUT" ou majuscule(actif) = "ETAT", actif + " = 'ACTIF'", actif + " = 1")
    locale si_ = BL_NOUVEAU("IF", "tsql")
    si_.props.condition = "NOT EXISTS (SELECT 1 FROM " + tc + " WHERE " + IA_CLE(client) + " = @client_id AND " + cond_actif + ")"
    si_.comm = {"Validation du client : il doit exister et être actif"}
    locale err = BL_NOUVEAU("RAISE", "tsql")
    err.props.message = "'Client inconnu ou inactif'"
    inserer(si_.alors, err)
    inserer(essai, si_)
  finsi
  si contient(u, "tva") ou contient(u, "taxe")
    inserer(decl, "@taux_tva DECIMAL(5, 2)")
    locale tt = sisinon(tva = nul, "TVA", tva.nom)
    locale col_taux = IA_COLONNE(tva, {"TAUX", "TAUX_TVA", "VALEUR", "POURCENTAGE"}, "TAUX")
    locale col_code = IA_COLONNE(tva, {"CODE", "CODE_TVA", "LIBELLE"}, "CODE")
    locale sel = BL_NOUVEAU("SELECT", "tsql")
    sel.props.colonnes = col_taux
    sel.props.into = "@taux_tva"
    sel.props.from = tt
    sel.props.where = col_code + " = @code_tva"
    sel.comm = {"Contrôle TVA : taux en vigueur pour le code demandé"}
    inserer(essai, sel)
    locale si2 = BL_NOUVEAU("IF", "tsql")
    si2.props.condition = "@taux_tva IS NULL OR @taux_tva < 0 OR @taux_tva > 30"
    locale err2 = BL_NOUVEAU("RAISE", "tsql")
    err2.props.message = "'Taux de TVA absent ou invalide'"
    inserer(si2.alors, err2)
    inserer(essai, si2)
  finsi
  && calcul des montants à partir des lignes de la commande
  locale lignes_cmd = sisinon(commande = nul, nul, IA_TABLE_LIGNES(majuscule(commande.nom)))
  si contient(u, "facture") ou contient(u, "montant") ou contient(u, "total")
    inserer(decl, "@total_ht DECIMAL(18, 2)")
    inserer(decl, "@montant_tva DECIMAL(18, 2)")
    locale tl = sisinon(lignes_cmd = nul, "LIGNE_COMMANDE", lignes_cmd.nom)
    locale q = IA_COLONNE(lignes_cmd, {"QUANTITE", "QTE"}, "QUANTITE")
    locale pu = IA_COLONNE(lignes_cmd, {"PRIX_UNITAIRE", "PU", "PRIX", "PRIX_HT"}, "PRIX_UNITAIRE")
    locale fk = IA_COLONNE(lignes_cmd, {"COMMANDE_ID", "ID_COMMANDE", "CMD_ID"}, "COMMANDE_ID")
    locale s3 = BL_NOUVEAU("SELECT", "tsql")
    s3.props.colonnes = "SUM(" + q + " * " + pu + ")"
    s3.props.into = "@total_ht"
    s3.props.from = tl
    s3.props.where = fk + " = @commande_id"
    s3.comm = {"Calcul du total hors taxes"}
    inserer(essai, s3)
    locale si3 = BL_NOUVEAU("IF", "tsql")
    si3.props.condition = "@total_ht IS NULL OR @total_ht <= 0"
    locale err3 = BL_NOUVEAU("RAISE", "tsql")
    err3.props.message = "'Commande vide : rien à facturer'"
    inserer(si3.alors, err3)
    inserer(essai, si3)
    si contient(u, "tva")
      locale st = BL_NOUVEAU("SET", "tsql")
      st.props.variable = "@montant_tva"
      st.props.valeur = "ROUND(@total_ht * @taux_tva / 100, 2)"
      inserer(essai, st)
    finsi
  finsi
  && écritures dans une transaction
  locale bt = BL_NOUVEAU("TRANSACTION", "tsql")
  bt.props.action = "BEGIN"
  inserer(essai, bt)
  locale tp = sisinon(principale = nul, nom_ent, principale.nom)
  locale cols = {}
  locale vals = {}
  si principale <> nul
    pour chaque c dans ST_COLONNES(principale.id)
      locale cn = majuscule(c.nom)
      locale v = IA_VALEUR_COLONNE(cn, c.pk)
      si v <> nul
        inserer(cols, c.nom)
        inserer(vals, v)
      finsi
    suivant
  finsi
  si #cols = 0
    cols = {"CLIENT_ID", "DATE_CREATION", "STATUT"}
    vals = {"@client_id", "CURRENT_TIMESTAMP", "'NOUVEAU'"}
  finsi
  locale ins = BL_NOUVEAU("INSERT", "tsql")
  ins.props.cible = tp
  ins.props.colonnes = joindre(cols, ", ")
  ins.props.source = "VALUES (" + joindre(vals, ", ") + ")"
  ins.comm = {"Création de l'en-tête " + minuscule(tp)}
  inserer(essai, ins)
  locale idv = BL_NOUVEAU("SET", "tsql")
  idv.props.variable = "@" + minuscule(nom_ent) + "_id"
  idv.props.valeur = "SCOPE_IDENTITY()"
  inserer(essai, idv)
  && lignes : recopie des lignes de la commande
  locale lignes_ent = IA_TABLE_LIGNES(majuscule(tp))
  si lignes_ent <> nul et lignes_cmd <> nul
    locale cl = {}
    locale sl = {}
    pour chaque c dans ST_COLONNES(lignes_ent.id)
      locale cn = majuscule(c.nom)
      si non c.pk
        si contient(cn, majuscule(tp)) et finitpar(cn, "_ID")
          inserer(cl, c.nom)
          inserer(sl, "@" + minuscule(nom_ent) + "_id")
        sinonsi IA_COLONNE(lignes_cmd, {cn}, nul) <> nul
          inserer(cl, c.nom)
          inserer(sl, "l." + IA_COLONNE(lignes_cmd, {cn}, cn))
        finsi
      finsi
    suivant
    si #cl > 0
      locale il = BL_NOUVEAU("INSERT", "tsql")
      il.props.cible = lignes_ent.nom
      il.props.colonnes = joindre(cl, ", ")
      il.props.source = "SELECT " + joindre(sl, ", ") + " FROM " + lignes_cmd.nom + " l WHERE l." + IA_COLONNE(lignes_cmd, {"COMMANDE_ID", "ID_COMMANDE"}, "COMMANDE_ID") + " = @commande_id"
      il.comm = {"Recopie des lignes"}
      inserer(essai, il)
    finsi
  finsi
  si commande <> nul et (contient(u, "facture") ou contient(u, "commande"))
    locale up = BL_NOUVEAU("UPDATE", "tsql")
    up.props.cible = commande.nom
    up.props.set = IA_COLONNE(commande, {"STATUT", "ETAT"}, "STATUT") + " = '" + sisinon(verbe = "GENERER" ou verbe = "FACTURER", "FACTUREE", "TRAITEE") + "'"
    up.props.where = IA_CLE(commande) + " = @commande_id"
    inserer(essai, up)
  finsi
  si journal <> nul ou contient(u, "journal") ou contient(u, "trace")
    locale ij = BL_NOUVEAU("INSERT", "tsql")
    ij.props.cible = sisinon(journal = nul, "JOURNAL", journal.nom)
    ij.props.colonnes = "QUAND, OBJET, ACTION, CLE"
    ij.props.source = "VALUES (CURRENT_TIMESTAMP, '" + tp + "', '" + verbe + "', @" + minuscule(nom_ent) + "_id)"
    ij.comm = {"Trace de l'opération"}
    inserer(essai, ij)
  finsi
  locale co = BL_NOUVEAU("TRANSACTION", "tsql")
  co.props.action = "COMMIT"
  inserer(essai, co)
  si contient(u, "mail") ou contient(u, "notif") ou contient(u, "envoi")
    locale em = BL_NOUVEAU("EMAIL", "tsql")
    em.props.destinataires = "service@exemple.test"
    em.props.sujet = nom_ent + " créé(e)"
    inserer(essai, em)
  finsi
  si contient(u, "csv") ou contient(u, "export")
    locale ex = BL_NOUVEAU("CSV", "tsql")
    ex.props.sens = "export"
    ex.props.objet = tp
    ex.props.chemin = minuscule(tp) + ".csv"
    inserer(essai, ex)
  finsi
  locale sortie = BL_NOUVEAU("SET", "tsql")
  sortie.props.variable = "@" + minuscule(nom_ent) + "_cree"
  sortie.props.valeur = "@" + minuscule(nom_ent) + "_id"
  inserer(essai, sortie)
  && TRY / CATCH : annulation et erreur renvoyée
  locale tr = BL_NOUVEAU("TRY", "tsql")
  tr.essai = essai
  locale rb_si = BL_NOUVEAU("IF", "tsql")
  rb_si.props.condition = "@@TRANCOUNT > 0"
  locale rb = BL_NOUVEAU("TRANSACTION", "tsql")
  rb.props.action = "ROLLBACK"
  inserer(rb_si.alors, rb)
  inserer(tr.capture, rb_si)
  locale rr = BL_NOUVEAU("SQL", "tsql")
  rr.sql = "THROW"
  rr.genre = "RAISE"
  rr.props.message = "Erreur relancée"
  rr.modifie = faux
  inserer(tr.capture, rr)
  locale so = BL_NOUVEAU("SET", "tsql")
  so.props.variable = "NOCOUNT ON"
  so.props.option = vrai
  inserer(corps_, so)
  locale dc = BL_NOUVEAU("DECLARE", "tsql")
  dc.props.variables = joindre(decl, ", ")
  inserer(corps_, dc)
  inserer(corps_, tr)
  locale M = {entete = {genre = "PROCEDURE", nom = nom_proc, params = params_, sorties = {}, retour = "", texte = "", vue = faux}, ;
              corps = corps_, dialecte = "tsql", commentaire = {"Généré par AtlasSQL Studio à partir de la description :", description, ;
              "À relire et compléter avant mise en production."}, erreurs = {}}
  BL_NUMEROTER(M)
  M.vars = BL_VARIABLES(M)
retourner M

fonction IA_VALEUR_COLONNE(cn, pk)
  && valeur d'insertion proposée pour une colonne de l'en-tête (nul : colonne laissée de côté)
  si pk
    retourner nul
  finsi
  faire cas
  cas cn = "CLIENT_ID" ou cn = "ID_CLIENT"
    retourner "@client_id"
  cas cn = "COMMANDE_ID" ou cn = "ID_COMMANDE"
    retourner "@commande_id"
  cas contient(cn, "DATE")
    retourner "CURRENT_TIMESTAMP"
  cas cn = "TOTAL_HT" ou cn = "MONTANT_HT" ou cn = "HT"
    retourner "@total_ht"
  cas cn = "TVA" ou cn = "MONTANT_TVA" ou cn = "TOTAL_TVA"
    retourner "@montant_tva"
  cas cn = "TOTAL_TTC" ou cn = "MONTANT_TTC" ou cn = "TTC"
    retourner "@total_ht + @montant_tva"
  cas cn = "TAUX_TVA"
    retourner "@taux_tva"
  cas cn = "STATUT" ou cn = "ETAT"
    retourner "'EMISE'"
  fincas
retourner nul

fonction IA_GENERER_LLM(description, dial)
  && contexte : tables du projet citées dans la description (colonnes), puis relecture en blocs
  locale ctx = {}
  pour chaque mot dans IA_MOTS_ENTITES(description)
    locale t = IA_TABLE_POUR(mot)
    si t <> nul
      locale cs = {}
      pour chaque c dans ST_COLONNES(t.id)
        inserer(cs, c.nom + " " + sisinon(c.type_ = nul, "", c.type_) + sisinon(c.pk, " PK", ""))
      suivant
      inserer(ctx, "- " + t.nom + " (" + joindre(cs, ", ") + ")")
      locale tl = IA_TABLE_LIGNES(majuscule(t.nom))
      si tl <> nul
        locale cs2 = {}
        pour chaque c dans ST_COLONNES(tl.id)
          inserer(cs2, c.nom)
        suivant
        inserer(ctx, "- " + tl.nom + " (" + joindre(cs2, ", ") + ")")
      finsi
    finsi
  suivant
  locale p = "Écris une procédure stockée complète en " + ED_NOM_DIALECTE(dial) + " pour : " + description + car(10) + ;
             "Tables disponibles :" + car(10) + sisinon(#ctx = 0, "(aucune table correspondante connue)", joindre(ctx, car(10))) + car(10) + ;
             "Contraintes : contrôles en tête avec erreurs explicites, transaction pour les écritures, gestion d'erreurs. " + ;
             "Réponds uniquement par le code SQL, sans explication."
  locale r = IA_LLM(p)
  && extraire le bloc de code éventuel
  locale k = position("```", r)
  si k > 0
    r = souschaine(r, k + 3)
    locale nl = position(car(10), r)
    r = souschaine(r, nl + 1)
    locale k2 = position("```", r)
    si k2 > 0
      r = gauche(r, k2 - 1)
    finsi
  finsi
  locale M = BL_ANALYSER(r, dial)
  M.commentaire = {"Généré par " + IA_LIBELLE_MOTEUR() + " à partir de la description :", description}
  M.description = description
retourner M

&&
&& Réglages du moteur
&&

procedure IA_REGLAGES(ev)
  locale d = ui.fenetre{titre = "Moteur de l'assistant", largeur = 560, hauteur = 400, parent = fen, modale = vrai, sombre = REG.sombre}
  d.marge = 12
  d.espacement = 8
  d:ajouter(ui.etiquette("Moteur utilisé pour rédiger les réponses (le moteur intégré fournit toujours les faits) :"))
  IAR = {fen = d}
  IAR.radio = d:ajouter(ui.radio("Moteur intégré (règles, hors ligne)", "Modèle local GGUF (paquet llm)", "Serveur compatible OpenAI (Ollama, LM Studio, mlx_lm.server…)"))
  locale m = IA_MOTEUR()
  IAR.radio.valeur = sisinon(m = "local", "2", sisinon(m = "http", "3", "1"))
  d:ajouter(ui.etiquette("Fichier du modèle GGUF"))
  IAR.modele = d:ajouter(ui.saisie{texte = sisinon(REG.ia_modele = nul, "", REG.ia_modele), indication = "…/qwen2.5-coder-1.5b-instruct-q4_k_m.gguf"})
  d:ajouter(ui.etiquette("URL du serveur (…/v1/chat/completions) · nom du modèle · variable d'environnement de la clé"))
  IAR.url = d:ajouter(ui.saisie{texte = sisinon(REG.ia_url = nul ou REG.ia_url = "", "http://localhost:11434/v1/chat/completions", REG.ia_url)})
  IAR.nom = d:ajouter(ui.saisie{texte = sisinon(REG.ia_nom = nul ou REG.ia_nom = "", "qwen2.5-coder", REG.ia_nom)})
  IAR.cle = d:ajouter(ui.saisie{texte = sisinon(REG.ia_cle_env = nul, "", REG.ia_cle_env), indication = "ex. OPENAI_API_KEY (vide : aucune clé)"})
  locale r = d:ajouter(ui.rangee())
  locale bp = r:ajouter(ui.bouton("Parcourir…"))
  bp.surclic = @IA_REGLAGES_PARCOURIR
  locale bo = r:ajouter(ui.bouton("Enregistrer", {defaut = vrai}))
  bo.surclic = @IA_REGLAGES_OK
  locale ba = r:ajouter(ui.bouton("Annuler", {annuler = vrai}))
  ba.surclic = @IA_REGLAGES_ANNULER
retourner

procedure IA_REGLAGES_PARCOURIR(ev)
  locale p = ui.ouvrirfichier{titre = "Modèle GGUF", filtre = "GGUF|*.gguf"}
  si p <> nul
    IAR.modele.valeur = p
  finsi
retourner

procedure IA_REGLAGES_OK(ev)
  locale i = valeur(IAR.radio.valeur)
  REG.ia_moteur = sisinon(i = 2, "local", sisinon(i = 3, "http", "regles"))
  REG.ia_modele = IAR.modele.valeur
  REG.ia_url = IAR.url.valeur
  REG.ia_nom = IAR.nom.valeur
  REG.ia_cle_env = IAR.cle.valeur
  ECRIRE_REGLAGES()
  IAR.fen:fermer()
  STATUT("Assistant : " + IA_LIBELLE_MOTEUR())
retourner

procedure IA_REGLAGES_ANNULER(ev)
  IAR.fen:fermer()
retourner
