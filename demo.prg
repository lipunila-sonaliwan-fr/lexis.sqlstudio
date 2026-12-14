&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& SQL Studio : patrimoine de démonstration (entièrement fictif).
&&
&& « Hexalis Distribution », entreprise imaginaire :
&&   Ventes, Comptabilité   SQL Server (T-SQL)   clients, commandes, factures, écritures
&&   Logistique             Firebird (PSQL)       stocks, réservations, package d'expédition
&&   Analytique             DuckDB                entrepôt de données, vues, macro
&&   Plateforme             API REST, jobs, flux ETL, connecteurs, fichiers échangés
&& Il contient volontairement des cas à détecter : récursion, code mort, procédure inutilisée,
&& SQL dynamique (dépendance cachée), déclencheurs implicites, boucle ligne à ligne.
&& Le code passe par le même chemin qu'une vraie importation (découpage, liens, analyses).

procedure DM_OBJ(l, genre_, module_, sm, nom, dial, def)
  inserer(l, {genre = genre_, nom = nom, sch = sisinon(dial = "tsql", "dbo", ""), module = module_, sousmodule = sm, dialecte = dial, ;
              definition = def, cle = minuscule(module_ + "." + nom)})
retourner

procedure DM_TABLE(l, cols, liens_, module_, sm, nom, dial, spec, nb)
  && spec : « ID INT PK, CLIENT_ID INT FK CLIENT, NOM VARCHAR(100) »
  locale o = {genre = "TABLE", nom = nom, sch = sisinon(dial = "tsql", "dbo", ""), module = module_, sousmodule = sm, dialecte = dial, ;
              nb_lignes = nb, cle = minuscule(module_ + "." + nom)}
  inserer(l, o)
  locale k = 0
  pour chaque morceau dans BL_MORCEAUX(spec)
    locale p = decouper(rogner(morceau), " ")
    k += 1
    locale c = {cle_objet = o.cle, nom = p[1], ordre = k, type = sisinon(#p >= 2, p[2], "INT"), pk = faux, nullable = vrai, fk_vers = nul}
    pour i = 3 a #p
      si p[i] = "PK"
        c.pk = vrai
        c.nullable = faux
      sinonsi p[i] = "NN"
        c.nullable = faux
      sinonsi p[i] = "FK" et i < #p
        c.fk_vers = p[i + 1]
        inserer(liens_, {de = o.cle, vers_nom = p[i + 1], nature = "FK"})
      finsi
    suivant
    inserer(cols, c)
  suivant
retourner

procedure DM_CHARGER()
  locale l = {}
  locale cols = {}
  locale fks = {}
  && ---------------------------------------------------------------- Ventes (T-SQL)
  DM_TABLE(l, cols, fks, "Ventes", "Clients", "CLIENT", "tsql", "ID INT PK, NOM NVARCHAR(120) NN, EMAIL NVARCHAR(200), SEGMENT VARCHAR(20), ACTIF BIT NN, DATE_CREATION DATETIME2", 48210)
  DM_TABLE(l, cols, fks, "Ventes", "Clients", "ADRESSE_CLIENT", "tsql", "ID INT PK, CLIENT_ID INT FK CLIENT, RUE NVARCHAR(200), VILLE NVARCHAR(80), CODE_POSTAL VARCHAR(10)", 61002)
  DM_TABLE(l, cols, fks, "Ventes", "Commandes", "COMMANDE", "tsql", "ID INT PK, CLIENT_ID INT FK CLIENT, DATE_COMMANDE DATETIME2 NN, STATUT VARCHAR(20) NN, TOTAL_HT DECIMAL(18,2), REMISE DECIMAL(5,2)", 512340)
  DM_TABLE(l, cols, fks, "Ventes", "Commandes", "LIGNE_COMMANDE", "tsql", "ID INT PK, COMMANDE_ID INT FK COMMANDE, ARTICLE_ID INT, QUANTITE INT NN, PRIX_UNITAIRE DECIMAL(18,2) NN", 2210400)
  DM_TABLE(l, cols, fks, "Ventes", "Facturation", "FACTURE", "tsql", "ID INT PK, CLIENT_ID INT FK CLIENT, COMMANDE_ID INT FK COMMANDE, DATE_FACTURE DATETIME2 NN, TOTAL_HT DECIMAL(18,2), MONTANT_TVA DECIMAL(18,2), TOTAL_TTC DECIMAL(18,2), STATUT VARCHAR(20) NN, DATE_ECHEANCE DATE", 498770)
  DM_TABLE(l, cols, fks, "Ventes", "Facturation", "LIGNE_FACTURE", "tsql", "ID INT PK, FACTURE_ID INT FK FACTURE, ARTICLE_ID INT, QUANTITE INT, PRIX_UNITAIRE DECIMAL(18,2)", 2150000)
  DM_TABLE(l, cols, fks, "Ventes", "Facturation", "RELANCE", "tsql", "ID INT PK, FACTURE_ID INT FK FACTURE, DATE_RELANCE DATETIME2, NIVEAU INT", 35400)
  DM_TABLE(l, cols, fks, "Ventes", "Référentiel", "TVA", "tsql", "CODE VARCHAR(10) PK, TAUX DECIMAL(5,2) NN, LIBELLE NVARCHAR(60)", 4)
  DM_TABLE(l, cols, fks, "Ventes", "Référentiel", "JOURNAL", "tsql", "ID BIGINT PK, QUAND DATETIME2, OBJET VARCHAR(60), ACTION VARCHAR(30), CLE INT", 3800000)
  DM_TABLE(l, cols, fks, "Ventes", "Référentiel", "ARCHIVE_FACTURE", "tsql", "ID INT PK, CLIENT_ID INT, DATE_FACTURE DATETIME2, TOTAL_TTC DECIMAL(18,2)", 1200000)
  DM_OBJ(l, "FONCTION", "Ventes", "Référentiel", "FN_TAUX_TVA", "tsql", [[CREATE FUNCTION dbo.FN_TAUX_TVA (@code VARCHAR(10))
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @taux DECIMAL(5,2);
    SELECT @taux = TAUX FROM dbo.TVA WHERE CODE = @code;
    RETURN ISNULL(@taux, 20.00);
END]])
  DM_OBJ(l, "FONCTION", "Ventes", "Facturation", "FN_MONTANT_TTC", "tsql", [[CREATE FUNCTION dbo.FN_MONTANT_TTC (@ht DECIMAL(18,2), @code_tva VARCHAR(10))
RETURNS DECIMAL(18,2)
AS
BEGIN
    RETURN ROUND(@ht * (1 + dbo.FN_TAUX_TVA(@code_tva) / 100), 2);
END]])
  DM_OBJ(l, "FONCTION", "Ventes", "Clients", "FN_REMISE_CLIENT", "tsql", [[CREATE FUNCTION dbo.FN_REMISE_CLIENT (@client_id INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @segment VARCHAR(20), @ca DECIMAL(18,2);
    SELECT @segment = SEGMENT FROM dbo.CLIENT WHERE ID = @client_id;
    SELECT @ca = SUM(TOTAL_HT) FROM dbo.FACTURE WHERE CLIENT_ID = @client_id AND DATE_FACTURE >= DATEADD(YEAR, -1, GETDATE());
    IF @segment = 'GRAND_COMPTE'
        RETURN 8.0;
    ELSE IF @ca > 100000
        RETURN 5.0;
    ELSE IF @ca > 20000
        RETURN 2.5;
    ELSE
        RETURN 0;
    RETURN 0;
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Clients", "SP_CLIENT_CREER", "tsql", [[CREATE PROCEDURE dbo.SP_CLIENT_CREER
    @nom NVARCHAR(120),
    @email NVARCHAR(200),
    @segment VARCHAR(20) = 'STANDARD',
    @client_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    -- un courriel ne peut appartenir qu'à un seul client
    IF EXISTS (SELECT 1 FROM dbo.CLIENT WHERE EMAIL = @email)
        THROW 50010, 'Adresse électronique déjà utilisée', 1;
    INSERT INTO dbo.CLIENT (NOM, EMAIL, SEGMENT, ACTIF, DATE_CREATION)
    VALUES (@nom, @email, @segment, 1, SYSDATETIME());
    SET @client_id = SCOPE_IDENTITY();
    INSERT INTO dbo.JOURNAL (QUAND, OBJET, ACTION, CLE) VALUES (SYSDATETIME(), 'CLIENT', 'CREATION', @client_id);
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Clients", "SP_CLIENT_DESACTIVER", "tsql", [[CREATE PROCEDURE dbo.SP_CLIENT_DESACTIVER @client_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.FACTURE WHERE CLIENT_ID = @client_id AND STATUT = 'EMISE')
    BEGIN
        RAISERROR('Factures en attente : désactivation impossible', 16, 1);
        RETURN;
    END
    UPDATE dbo.CLIENT SET ACTIF = 0 WHERE ID = @client_id;
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Commandes", "SP_COMMANDE_CREER", "tsql", [[CREATE PROCEDURE dbo.SP_COMMANDE_CREER
    @client_id INT,
    @commande_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.CLIENT WHERE ID = @client_id AND ACTIF = 1)
        THROW 50001, 'Client inconnu ou inactif', 1;
    INSERT INTO dbo.COMMANDE (CLIENT_ID, DATE_COMMANDE, STATUT, TOTAL_HT, REMISE)
    VALUES (@client_id, SYSDATETIME(), 'BROUILLON', 0, dbo.FN_REMISE_CLIENT(@client_id));
    SET @commande_id = SCOPE_IDENTITY();
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Commandes", "SP_COMMANDE_AJOUTER_LIGNE", "tsql", [[CREATE PROCEDURE dbo.SP_COMMANDE_AJOUTER_LIGNE
    @commande_id INT, @article_id INT, @quantite INT, @prix DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    IF @quantite <= 0
        THROW 50002, 'Quantité invalide', 1;
    INSERT INTO dbo.LIGNE_COMMANDE (COMMANDE_ID, ARTICLE_ID, QUANTITE, PRIX_UNITAIRE)
    VALUES (@commande_id, @article_id, @quantite, @prix);
    EXEC dbo.SP_COMMANDE_RECALCULER @commande_id;
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Commandes", "SP_COMMANDE_RECALCULER", "tsql", [[CREATE PROCEDURE dbo.SP_COMMANDE_RECALCULER @commande_id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE c SET TOTAL_HT = x.TOTAL
    FROM dbo.COMMANDE c
    JOIN (SELECT COMMANDE_ID, SUM(QUANTITE * PRIX_UNITAIRE) AS TOTAL FROM dbo.LIGNE_COMMANDE GROUP BY COMMANDE_ID) x ON x.COMMANDE_ID = c.ID
    WHERE c.ID = @commande_id;
    -- la remise dépend du total, qui dépend de la remise : appel croisé
    EXEC dbo.SP_REMISE_APPLIQUER @commande_id;
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Commandes", "SP_REMISE_APPLIQUER", "tsql", [[CREATE PROCEDURE dbo.SP_REMISE_APPLIQUER @commande_id INT
AS
BEGIN
    DECLARE @remise DECIMAL(5,2), @ancienne DECIMAL(5,2), @client INT;
    SELECT @client = CLIENT_ID, @ancienne = REMISE FROM dbo.COMMANDE WHERE ID = @commande_id;
    SET @remise = dbo.FN_REMISE_CLIENT(@client);
    IF @remise <> @ancienne
    BEGIN
        UPDATE dbo.COMMANDE SET REMISE = @remise WHERE ID = @commande_id;
        EXEC dbo.SP_COMMANDE_RECALCULER @commande_id;
    END
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Commandes", "SP_COMMANDE_VALIDER", "tsql", [[CREATE PROCEDURE dbo.SP_COMMANDE_VALIDER @commande_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @statut VARCHAR(20);
    SELECT @statut = STATUT FROM dbo.COMMANDE WHERE ID = @commande_id;
    IF @statut <> 'BROUILLON'
        THROW 50003, 'Seule une commande en brouillon peut être validée', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.LIGNE_COMMANDE WHERE COMMANDE_ID = @commande_id)
        THROW 50004, 'Commande vide', 1;
    UPDATE dbo.COMMANDE SET STATUT = 'VALIDEE' WHERE ID = @commande_id;
    EXEC dbo.SP_FACTURE_EMETTRE @commande_id = @commande_id;
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Facturation", "SP_FACTURE_EMETTRE", "tsql", [[CREATE PROCEDURE dbo.SP_FACTURE_EMETTRE
    @commande_id INT,
    @code_tva VARCHAR(10) = 'NORMAL',
    @facture_id INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @client_id INT, @total_ht DECIMAL(18,2), @tva DECIMAL(18,2), @remise DECIMAL(5,2), @segment VARCHAR(20), @echeance INT;
    -- contrôles
    SELECT @client_id = c.CLIENT_ID, @remise = c.REMISE, @segment = k.SEGMENT
    FROM dbo.COMMANDE c JOIN dbo.CLIENT k ON k.ID = c.CLIENT_ID
    WHERE c.ID = @commande_id AND c.STATUT = 'VALIDEE';
    IF @client_id IS NULL
        THROW 50020, 'Commande introuvable ou non validée', 1;
    -- délai de paiement selon le segment
    IF @segment = 'GRAND_COMPTE'
        SET @echeance = 60;
    ELSE IF @segment = 'PME'
        SET @echeance = 45;
    ELSE IF @segment = 'PARTICULIER'
        SET @echeance = 0;
    ELSE
        SET @echeance = 30;
    SELECT @total_ht = SUM(QUANTITE * PRIX_UNITAIRE) * (1 - ISNULL(@remise, 0) / 100)
    FROM dbo.LIGNE_COMMANDE WHERE COMMANDE_ID = @commande_id;
    SET @tva = ROUND(@total_ht * dbo.FN_TAUX_TVA(@code_tva) / 100, 2);
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO dbo.FACTURE (CLIENT_ID, COMMANDE_ID, DATE_FACTURE, TOTAL_HT, MONTANT_TVA, TOTAL_TTC, STATUT, DATE_ECHEANCE)
        VALUES (@client_id, @commande_id, SYSDATETIME(), @total_ht, @tva, @total_ht + @tva, 'EMISE', DATEADD(DAY, @echeance, GETDATE()));
        SET @facture_id = SCOPE_IDENTITY();
        INSERT INTO dbo.LIGNE_FACTURE (FACTURE_ID, ARTICLE_ID, QUANTITE, PRIX_UNITAIRE)
        SELECT @facture_id, ARTICLE_ID, QUANTITE, PRIX_UNITAIRE FROM dbo.LIGNE_COMMANDE WHERE COMMANDE_ID = @commande_id;
        UPDATE dbo.COMMANDE SET STATUT = 'FACTUREE' WHERE ID = @commande_id;
        EXEC compta.SP_ECRITURE_FACTURE @facture_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;
        EXEC msdb.dbo.sp_send_dbmail @recipients = 'facturation@exemple.test', @subject = 'Échec d''émission de facture';
        THROW;
    END CATCH
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Facturation", "SP_FACTURE_LIRE", "tsql", [[CREATE PROCEDURE dbo.SP_FACTURE_LIRE @facture_id INT
AS
SELECT f.ID, f.DATE_FACTURE, f.TOTAL_TTC, f.STATUT, c.NOM, l.ARTICLE_ID, l.QUANTITE, l.PRIX_UNITAIRE
FROM dbo.FACTURE f
JOIN dbo.CLIENT c ON c.ID = f.CLIENT_ID
LEFT JOIN dbo.LIGNE_FACTURE l ON l.FACTURE_ID = f.ID
WHERE f.ID = @facture_id
ORDER BY l.ID]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Facturation", "SP_FACTURE_RELANCER", "tsql", [[CREATE PROCEDURE dbo.SP_FACTURE_RELANCER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id INT, @email NVARCHAR(200), @niveau INT;
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT f.ID, c.EMAIL FROM dbo.V_FACTURES_IMPAYEES f JOIN dbo.CLIENT c ON c.ID = f.CLIENT_ID;
    OPEN cur;
    FETCH NEXT FROM cur INTO @id, @email;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SELECT @niveau = ISNULL(MAX(NIVEAU), 0) + 1 FROM dbo.RELANCE WHERE FACTURE_ID = @id;
        INSERT INTO dbo.RELANCE (FACTURE_ID, DATE_RELANCE, NIVEAU) VALUES (@id, SYSDATETIME(), @niveau);
        IF @niveau >= 3
            UPDATE dbo.FACTURE SET STATUT = 'CONTENTIEUX' WHERE ID = @id;
        EXEC msdb.dbo.sp_send_dbmail @recipients = @email, @subject = 'Rappel : facture impayée';
        FETCH NEXT FROM cur INTO @id, @email;
    END
    CLOSE cur;
    DEALLOCATE cur;
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Facturation", "SP_FACTURE_ANNULER", "tsql", [[CREATE PROCEDURE dbo.SP_FACTURE_ANNULER @facture_id INT, @motif NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        UPDATE dbo.FACTURE SET STATUT = 'ANNULEE' WHERE ID = @facture_id AND STATUT = 'EMISE';
        IF @@ROWCOUNT = 0
            THROW 50030, 'Facture absente ou déjà réglée', 1;
        EXEC compta.SP_ECRITURE_FACTURE @facture_id, @extourne = 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Facturation", "SP_FACTURE_ANCIEN_CALCUL", "tsql", [[CREATE PROCEDURE dbo.SP_FACTURE_ANCIEN_CALCUL @facture_id INT
AS
BEGIN
    -- ancienne règle de calcul, remplacée par SP_FACTURE_EMETTRE (plus appelée)
    DECLARE @total DECIMAL(18,2), @inutile INT;
    SELECT @total = SUM(QUANTITE * PRIX_UNITAIRE) FROM dbo.LIGNE_FACTURE WHERE FACTURE_ID = @facture_id;
    IF 1 = 0
    BEGIN
        UPDATE dbo.FACTURE SET TOTAL_HT = @total * 0.9 WHERE ID = @facture_id;
    END
    UPDATE dbo.FACTURE SET TOTAL_HT = @total WHERE ID = @facture_id;
    RETURN;
    UPDATE dbo.FACTURE SET TOTAL_TTC = dbo.FN_MONTANT_TTC(@total, 'NORMAL') WHERE ID = @facture_id;
END]])
  DM_OBJ(l, "PROCEDURE", "Ventes", "Référentiel", "SP_ARCHIVER_DYNAMIQUE", "tsql", [[CREATE PROCEDURE dbo.SP_ARCHIVER_DYNAMIQUE @annee INT
AS
BEGIN
    DECLARE @sql NVARCHAR(MAX);
    -- le nom des tables n'apparaît que dans le texte exécuté : dépendance cachée
    SET @sql = N'INSERT INTO dbo.ARCHIVE_FACTURE (ID, CLIENT_ID, DATE_FACTURE, TOTAL_TTC) SELECT ID, CLIENT_ID, DATE_FACTURE, TOTAL_TTC FROM dbo.FACTURE WHERE YEAR(DATE_FACTURE) = ' + CAST(@annee AS NVARCHAR(4));
    EXEC (@sql);
    SET @sql = N'DELETE FROM dbo.FACTURE WHERE YEAR(DATE_FACTURE) = @a AND STATUT = ''PAYEE''';
    EXEC sp_executesql @sql, N'@a INT', @a = @annee;
END]])
  DM_OBJ(l, "DECLENCHEUR", "Ventes", "Facturation", "TR_FACTURE_JOURNAL", "tsql", [[CREATE TRIGGER dbo.TR_FACTURE_JOURNAL ON dbo.FACTURE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.JOURNAL (QUAND, OBJET, ACTION, CLE)
    SELECT SYSDATETIME(), 'FACTURE', CASE WHEN EXISTS (SELECT 1 FROM deleted) THEN 'MODIFICATION' ELSE 'CREATION' END, i.ID
    FROM inserted i;
END]])
  DM_OBJ(l, "VUE", "Ventes", "Facturation", "V_FACTURES_IMPAYEES", "tsql", [[CREATE VIEW dbo.V_FACTURES_IMPAYEES AS
SELECT f.ID, f.CLIENT_ID, f.TOTAL_TTC, f.DATE_ECHEANCE, DATEDIFF(DAY, f.DATE_ECHEANCE, GETDATE()) AS JOURS_RETARD
FROM dbo.FACTURE f
WHERE f.STATUT IN ('EMISE', 'CONTENTIEUX') AND f.DATE_ECHEANCE < GETDATE()]])
  DM_OBJ(l, "VUE", "Ventes", "Clients", "V_CA_CLIENT", "tsql", [[CREATE VIEW dbo.V_CA_CLIENT AS
SELECT c.ID, c.NOM, c.SEGMENT, SUM(f.TOTAL_HT) AS CA_HT, COUNT(*) AS NB_FACTURES
FROM dbo.CLIENT c
JOIN dbo.FACTURE f ON f.CLIENT_ID = c.ID
WHERE f.STATUT <> 'ANNULEE'
GROUP BY c.ID, c.NOM, c.SEGMENT]])
  && ---------------------------------------------------------------- Comptabilité (T-SQL)
  DM_TABLE(l, cols, fks, "Comptabilité", "Écritures", "COMPTE", "tsql", "NUMERO VARCHAR(10) PK, LIBELLE NVARCHAR(120), CLASSE INT", 820)
  DM_TABLE(l, cols, fks, "Comptabilité", "Écritures", "ECRITURE", "tsql", "ID BIGINT PK, DATE_ECRITURE DATE NN, COMPTE VARCHAR(10) FK COMPTE, DEBIT DECIMAL(18,2), CREDIT DECIMAL(18,2), PIECE VARCHAR(30), EXERCICE INT FK EXERCICE", 9400000)
  DM_TABLE(l, cols, fks, "Comptabilité", "Clôture", "EXERCICE", "tsql", "ANNEE INT PK, DEBUT DATE, FIN DATE, CLOS BIT", 12)
  DM_TABLE(l, cols, fks, "Comptabilité", "Trésorerie", "PAIEMENT", "tsql", "ID INT PK, FACTURE_ID INT, DATE_PAIEMENT DATE, MONTANT DECIMAL(18,2), REFERENCE_BANQUE VARCHAR(40)", 470000)
  DM_TABLE(l, cols, fks, "Comptabilité", "Trésorerie", "RELEVE_BANCAIRE", "tsql", "ID INT PK, DATE_OPERATION DATE, LIBELLE NVARCHAR(200), MONTANT DECIMAL(18,2), RAPPROCHE BIT", 820000)
  DM_OBJ(l, "PROCEDURE", "Comptabilité", "Écritures", "SP_ECRITURE_FACTURE", "tsql", [[CREATE PROCEDURE compta.SP_ECRITURE_FACTURE @facture_id INT, @extourne BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ht DECIMAL(18,2), @tva DECIMAL(18,2), @ttc DECIMAL(18,2), @sens INT, @annee INT;
    SELECT @ht = TOTAL_HT, @tva = MONTANT_TVA, @ttc = TOTAL_TTC, @annee = YEAR(DATE_FACTURE) FROM dbo.FACTURE WHERE ID = @facture_id;
    SET @sens = CASE WHEN @extourne = 1 THEN -1 ELSE 1 END;
    IF EXISTS (SELECT 1 FROM compta.EXERCICE WHERE ANNEE = @annee AND CLOS = 1)
        THROW 50100, 'Exercice clos', 1;
    INSERT INTO compta.ECRITURE (DATE_ECRITURE, COMPTE, DEBIT, CREDIT, PIECE, EXERCICE)
    VALUES (CAST(GETDATE() AS DATE), '411000', @ttc * @sens, 0, CONCAT('F', @facture_id), @annee),
           (CAST(GETDATE() AS DATE), '706000', 0, @ht * @sens, CONCAT('F', @facture_id), @annee),
           (CAST(GETDATE() AS DATE), '445710', 0, @tva * @sens, CONCAT('F', @facture_id), @annee);
END]])
  DM_OBJ(l, "PROCEDURE", "Comptabilité", "Clôture", "SP_CLOTURE_MENSUELLE", "tsql", [[CREATE PROCEDURE compta.SP_CLOTURE_MENSUELLE @annee INT, @mois INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @compte VARCHAR(10), @solde DECIMAL(18,2);
    DECLARE c_comptes CURSOR LOCAL FOR SELECT NUMERO FROM compta.COMPTE WHERE CLASSE IN (6, 7);
    OPEN c_comptes;
    FETCH NEXT FROM c_comptes INTO @compte;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @solde = compta.FN_SOLDE_COMPTE(@compte, @annee, @mois);
        IF @solde <> 0
            INSERT INTO compta.ECRITURE (DATE_ECRITURE, COMPTE, DEBIT, CREDIT, PIECE, EXERCICE)
            VALUES (EOMONTH(DATEFROMPARTS(@annee, @mois, 1)), @compte, 0, 0, 'CLOTURE', @annee);
        FETCH NEXT FROM c_comptes INTO @compte;
    END
    CLOSE c_comptes;
    DEALLOCATE c_comptes;
    IF @mois = 12
        UPDATE compta.EXERCICE SET CLOS = 1 WHERE ANNEE = @annee;
END]])
  DM_OBJ(l, "FONCTION", "Comptabilité", "Écritures", "FN_SOLDE_COMPTE", "tsql", [[CREATE FUNCTION compta.FN_SOLDE_COMPTE (@compte VARCHAR(10), @annee INT, @mois INT)
RETURNS DECIMAL(18,2)
AS
BEGIN
    RETURN (SELECT SUM(DEBIT - CREDIT) FROM compta.ECRITURE
            WHERE COMPTE = @compte AND EXERCICE = @annee AND MONTH(DATE_ECRITURE) <= @mois);
END]])
  DM_OBJ(l, "VUE", "Comptabilité", "Écritures", "V_BALANCE", "tsql", [[CREATE VIEW compta.V_BALANCE AS
SELECT e.EXERCICE, e.COMPTE, c.LIBELLE, SUM(e.DEBIT) AS DEBIT, SUM(e.CREDIT) AS CREDIT, SUM(e.DEBIT - e.CREDIT) AS SOLDE
FROM compta.ECRITURE e JOIN compta.COMPTE c ON c.NUMERO = e.COMPTE
GROUP BY e.EXERCICE, e.COMPTE, c.LIBELLE]])
  DM_OBJ(l, "PROCEDURE", "Comptabilité", "Trésorerie", "SP_PAIEMENT_RAPPROCHER", "tsql", [[CREATE PROCEDURE compta.SP_PAIEMENT_RAPPROCHER
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO compta.PAIEMENT (FACTURE_ID, DATE_PAIEMENT, MONTANT, REFERENCE_BANQUE)
    SELECT f.ID, r.DATE_OPERATION, r.MONTANT, CAST(r.ID AS VARCHAR(40))
    FROM compta.RELEVE_BANCAIRE r
    JOIN dbo.FACTURE f ON r.LIBELLE LIKE '%F' + CAST(f.ID AS VARCHAR(12)) + '%' AND r.MONTANT = f.TOTAL_TTC
    WHERE r.RAPPROCHE = 0;
    UPDATE f SET STATUT = 'PAYEE'
    FROM dbo.FACTURE f JOIN compta.PAIEMENT p ON p.FACTURE_ID = f.ID
    WHERE f.STATUT IN ('EMISE', 'CONTENTIEUX');
    UPDATE compta.RELEVE_BANCAIRE SET RAPPROCHE = 1 WHERE RAPPROCHE = 0;
END]])
  && ---------------------------------------------------------------- Logistique (Firebird PSQL)
  DM_TABLE(l, cols, fks, "Logistique", "Stocks", "ARTICLE", "psql", "ID INTEGER PK, REFERENCE VARCHAR(30) NN, LIBELLE VARCHAR(120), PRIX_UNITAIRE NUMERIC(18,2), SEUIL_REAPPRO INTEGER", 18400)
  DM_TABLE(l, cols, fks, "Logistique", "Stocks", "ENTREPOT", "psql", "ID INTEGER PK, NOM VARCHAR(60), VILLE VARCHAR(60)", 6)
  DM_TABLE(l, cols, fks, "Logistique", "Stocks", "STOCK", "psql", "ARTICLE_ID INTEGER FK ARTICLE, ENTREPOT_ID INTEGER FK ENTREPOT, QUANTITE INTEGER NN, RESERVE INTEGER NN", 74000)
  DM_TABLE(l, cols, fks, "Logistique", "Stocks", "MOUVEMENT_STOCK", "psql", "ID BIGINT PK, ARTICLE_ID INTEGER FK ARTICLE, ENTREPOT_ID INTEGER, QUANTITE INTEGER, NATURE VARCHAR(10), QUAND TIMESTAMP", 12500000)
  DM_TABLE(l, cols, fks, "Logistique", "Approvisionnement", "COMMANDE_FOURNISSEUR", "psql", "ID INTEGER PK, ARTICLE_ID INTEGER FK ARTICLE, QUANTITE INTEGER, STATUT VARCHAR(20), CREEE TIMESTAMP", 91000)
  DM_TABLE(l, cols, fks, "Logistique", "Approvisionnement", "EXPEDITION", "psql", "ID INTEGER PK, COMMANDE_ID INTEGER, ENTREPOT_ID INTEGER, STATUT VARCHAR(20), TRANSPORTEUR VARCHAR(40)", 420000)
  DM_OBJ(l, "PROCEDURE", "Logistique", "Stocks", "P_STOCK_DISPONIBLE", "psql", [[CREATE OR ALTER PROCEDURE P_STOCK_DISPONIBLE (ARTICLE INTEGER)
RETURNS (ENTREPOT INTEGER, DISPONIBLE INTEGER)
AS
BEGIN
  FOR SELECT ENTREPOT_ID, QUANTITE - RESERVE FROM STOCK WHERE ARTICLE_ID = :ARTICLE
      INTO :ENTREPOT, :DISPONIBLE DO
  BEGIN
    IF (DISPONIBLE > 0) THEN
      SUSPEND;
  END
END]])
  DM_OBJ(l, "PROCEDURE", "Logistique", "Stocks", "P_STOCK_RESERVER", "psql", [[CREATE OR ALTER PROCEDURE P_STOCK_RESERVER (ARTICLE INTEGER, QTE INTEGER)
RETURNS (ENTREPOT INTEGER)
AS
DECLARE VARIABLE DISPO INTEGER;
BEGIN
  ENTREPOT = NULL;
  SELECT FIRST 1 ENTREPOT, DISPONIBLE FROM P_STOCK_DISPONIBLE(:ARTICLE) ORDER BY DISPONIBLE DESC INTO :ENTREPOT, :DISPO;
  IF (ENTREPOT IS NULL OR DISPO < QTE) THEN
  BEGIN
    EXECUTE PROCEDURE P_REAPPRO_CALCULER :ARTICLE;
    EXCEPTION E_STOCK_INSUFFISANT 'Stock insuffisant';
  END
  UPDATE STOCK SET RESERVE = RESERVE + :QTE WHERE ARTICLE_ID = :ARTICLE AND ENTREPOT_ID = :ENTREPOT;
  SUSPEND;
END]])
  DM_OBJ(l, "PROCEDURE", "Logistique", "Approvisionnement", "P_REAPPRO_CALCULER", "psql", [[CREATE OR ALTER PROCEDURE P_REAPPRO_CALCULER (ARTICLE INTEGER)
AS
DECLARE VARIABLE TOTAL INTEGER;
DECLARE VARIABLE SEUIL INTEGER;
BEGIN
  SELECT SUM(QUANTITE - RESERVE) FROM STOCK WHERE ARTICLE_ID = :ARTICLE INTO :TOTAL;
  SELECT SEUIL_REAPPRO FROM ARTICLE WHERE ID = :ARTICLE INTO :SEUIL;
  IF (COALESCE(TOTAL, 0) < SEUIL) THEN
    INSERT INTO COMMANDE_FOURNISSEUR (ARTICLE_ID, QUANTITE, STATUT, CREEE)
    VALUES (:ARTICLE, :SEUIL * 2, 'A_ENVOYER', CURRENT_TIMESTAMP);
END]])
  DM_OBJ(l, "PROCEDURE", "Logistique", "Stocks", "P_MOUVEMENT_ENREGISTRER", "psql", [[CREATE OR ALTER PROCEDURE P_MOUVEMENT_ENREGISTRER (ARTICLE INTEGER, ENTREPOT INTEGER, QTE INTEGER, NATURE VARCHAR(10))
AS
BEGIN
  IF (QTE = 0) THEN
    EXIT;
  INSERT INTO MOUVEMENT_STOCK (ARTICLE_ID, ENTREPOT_ID, QUANTITE, NATURE, QUAND)
  VALUES (:ARTICLE, :ENTREPOT, :QTE, :NATURE, CURRENT_TIMESTAMP);
  WHEN ANY DO
    EXCEPTION E_MOUVEMENT 'Mouvement refusé';
END]])
  DM_OBJ(l, "DECLENCHEUR", "Logistique", "Stocks", "TR_STOCK_MOUVEMENT", "psql", [[CREATE OR ALTER TRIGGER TR_STOCK_MOUVEMENT FOR MOUVEMENT_STOCK
ACTIVE AFTER INSERT POSITION 0
AS
BEGIN
  UPDATE OR INSERT INTO STOCK (ARTICLE_ID, ENTREPOT_ID, QUANTITE, RESERVE)
  VALUES (NEW.ARTICLE_ID, NEW.ENTREPOT_ID,
          COALESCE((SELECT QUANTITE FROM STOCK WHERE ARTICLE_ID = NEW.ARTICLE_ID AND ENTREPOT_ID = NEW.ENTREPOT_ID), 0) + NEW.QUANTITE, 0)
  MATCHING (ARTICLE_ID, ENTREPOT_ID);
END]])
  DM_OBJ(l, "FONCTION", "Logistique", "Stocks", "F_VALEUR_STOCK", "psql", [[CREATE OR ALTER FUNCTION F_VALEUR_STOCK (ENTREPOT INTEGER)
RETURNS NUMERIC(18,2)
AS
DECLARE VARIABLE V NUMERIC(18,2);
BEGIN
  SELECT SUM(s.QUANTITE * a.PRIX_UNITAIRE) FROM STOCK s JOIN ARTICLE a ON a.ID = s.ARTICLE_ID
  WHERE s.ENTREPOT_ID = :ENTREPOT INTO :V;
  RETURN COALESCE(V, 0);
END]])
  && package Firebird : il contient ses propres procédures (un niveau de plus sur la carte)
  DM_OBJ(l, "PAQUETAGE", "Logistique", "Approvisionnement", "PKG_EXPEDITION", "psql", [[CREATE OR ALTER PACKAGE PKG_EXPEDITION
AS
BEGIN
  PROCEDURE P_EXP_PREPARER (COMMANDE INTEGER);
  PROCEDURE P_EXP_EXPEDIER (EXPEDITION INTEGER, TRANSPORTEUR VARCHAR(40));
END]])
  inserer(l, {genre = "PROCEDURE", nom = "P_EXP_PREPARER", sch = "", module = "Logistique", sousmodule = "Approvisionnement", dialecte = "psql", ;
              paquetage = "PKG_EXPEDITION", cle = "logistique.p_exp_preparer", definition = [[CREATE OR ALTER PROCEDURE P_EXP_PREPARER (COMMANDE INTEGER)
AS
DECLARE VARIABLE ENT INTEGER;
BEGIN
  SELECT FIRST 1 ID FROM ENTREPOT INTO :ENT;
  INSERT INTO EXPEDITION (COMMANDE_ID, ENTREPOT_ID, STATUT) VALUES (:COMMANDE, :ENT, 'PREPARATION');
  EXECUTE PROCEDURE P_MOUVEMENT_ENREGISTRER 0, :ENT, 0, 'SORTIE';
END]]})
  inserer(l, {genre = "PROCEDURE", nom = "P_EXP_EXPEDIER", sch = "", module = "Logistique", sousmodule = "Approvisionnement", dialecte = "psql", ;
              paquetage = "PKG_EXPEDITION", cle = "logistique.p_exp_expedier", definition = [[CREATE OR ALTER PROCEDURE P_EXP_EXPEDIER (EXPEDITION INTEGER, TRANSPORTEUR VARCHAR(40))
AS
BEGIN
  UPDATE EXPEDITION SET STATUT = 'EXPEDIEE', TRANSPORTEUR = :TRANSPORTEUR WHERE ID = :EXPEDITION;
END]]})
  && ---------------------------------------------------------------- Analytique (DuckDB)
  DM_TABLE(l, cols, fks, "Analytique", "Entrepôt", "DIM_CLIENT", "pgsql", "CLIENT_ID INTEGER PK, NOM VARCHAR, SEGMENT VARCHAR, REGION VARCHAR", 48210)
  DM_TABLE(l, cols, fks, "Analytique", "Entrepôt", "DIM_ARTICLE", "pgsql", "ARTICLE_ID INTEGER PK, REFERENCE VARCHAR, FAMILLE VARCHAR", 18400)
  DM_TABLE(l, cols, fks, "Analytique", "Entrepôt", "DIM_TEMPS", "pgsql", "JOUR DATE PK, MOIS INTEGER, ANNEE INTEGER, TRIMESTRE INTEGER", 3650)
  DM_TABLE(l, cols, fks, "Analytique", "Entrepôt", "FAITS_VENTES", "pgsql", "JOUR DATE FK DIM_TEMPS, CLIENT_ID INTEGER FK DIM_CLIENT, ARTICLE_ID INTEGER FK DIM_ARTICLE, QUANTITE INTEGER, CA_HT DECIMAL(18,2)", 21000000)
  DM_OBJ(l, "VUE", "Analytique", "Restitution", "V_VENTES_MENSUELLES", "pgsql", [[CREATE VIEW V_VENTES_MENSUELLES AS
SELECT t.ANNEE, t.MOIS, a.FAMILLE, SUM(f.CA_HT) AS CA_HT, SUM(f.QUANTITE) AS QUANTITE
FROM FAITS_VENTES f
JOIN DIM_TEMPS t ON t.JOUR = f.JOUR
JOIN DIM_ARTICLE a ON a.ARTICLE_ID = f.ARTICLE_ID
GROUP BY ALL]])
  DM_OBJ(l, "VUE", "Analytique", "Restitution", "V_TOP_CLIENTS", "pgsql", [[CREATE VIEW V_TOP_CLIENTS AS
SELECT c.NOM, c.SEGMENT, SUM(f.CA_HT) AS CA_HT, M_CROISSANCE(SUM(f.CA_HT), 1000000) AS PART
FROM FAITS_VENTES f
JOIN DIM_CLIENT c ON c.CLIENT_ID = f.CLIENT_ID
GROUP BY ALL
ORDER BY CA_HT DESC
LIMIT 100]])
  DM_OBJ(l, "FONCTION", "Analytique", "Restitution", "M_CROISSANCE", "pgsql", "CREATE MACRO M_CROISSANCE(a, b) AS CASE WHEN b = 0 THEN NULL ELSE ROUND(100.0 * a / b, 2) END")
  DM_OBJ(l, "VUE_MAT", "Analytique", "Restitution", "AGG_CA_MOIS", "pgsql", [[CREATE TABLE AGG_CA_MOIS AS
SELECT ANNEE, MOIS, SUM(CA_HT) AS CA_HT FROM V_VENTES_MENSUELLES GROUP BY ALL]])
  && ---------------------------------------------------------------- Plateforme (API, jobs, flux, connecteurs)
  DM_OBJ(l, "API", "Plateforme", "API REST", "GET /api/v1/factures/{id}", "studio", [[REST GET '/api/v1/factures/{id}';
EXEC SP_FACTURE_LIRE :id;]])
  DM_OBJ(l, "API", "Plateforme", "API REST", "POST /api/v1/commandes", "studio", [[REST POST '/api/v1/commandes';
EXEC SP_COMMANDE_CREER :client_id;
EXEC SP_COMMANDE_AJOUTER_LIGNE :commande_id, :article_id, :quantite, :prix;]])
  DM_OBJ(l, "API", "Plateforme", "API REST", "POST /api/v1/commandes/{id}/validation", "studio", [[REST POST '/api/v1/commandes/{id}/validation';
EXEC P_STOCK_RESERVER :article, :quantite;
EXEC SP_COMMANDE_VALIDER :id;]])
  DM_OBJ(l, "API", "Plateforme", "API REST", "GET /api/v1/stocks/{article}", "studio", [[REST GET '/api/v1/stocks/{article}';
EXEC P_STOCK_DISPONIBLE :article;]])
  DM_OBJ(l, "API", "Plateforme", "API REST", "POST /api/v1/factures/{id}/annulation", "studio", [[REST POST '/api/v1/factures/{id}/annulation';
EXEC SP_FACTURE_ANNULER :id, :motif;]])
  DM_OBJ(l, "JOB", "Plateforme", "Jobs", "JOB_RELANCES_NUIT", "studio", [[-- tous les jours à 02:00
EXEC SP_FACTURE_RELANCER;]])
  DM_OBJ(l, "JOB", "Plateforme", "Jobs", "JOB_CLOTURE_MENSUELLE", "studio", [[-- dernier jour du mois à 23:00
EXEC SP_CLOTURE_MENSUELLE :annee, :mois;]])
  DM_OBJ(l, "JOB", "Plateforme", "Jobs", "JOB_ARCHIVAGE_ANNUEL", "studio", [[-- 1er février à 03:00
EXEC SP_ARCHIVER_DYNAMIQUE :annee;]])
  DM_OBJ(l, "ETL", "Plateforme", "Intégrations", "ETL_VENTES_VERS_DWH", "studio", [[-- chaque nuit : factures SQL Server -> entrepôt DuckDB
INSERT INTO FAITS_VENTES (JOUR, CLIENT_ID, ARTICLE_ID, QUANTITE, CA_HT)
SELECT CAST(f.DATE_FACTURE AS DATE), f.CLIENT_ID, l.ARTICLE_ID, l.QUANTITE, l.QUANTITE * l.PRIX_UNITAIRE
FROM FACTURE f JOIN LIGNE_FACTURE l ON l.FACTURE_ID = f.ID
WHERE f.DATE_FACTURE >= CURRENT_DATE - 1;
INSERT INTO DIM_CLIENT SELECT ID, NOM, SEGMENT, NULL FROM CLIENT;
CSV EXPORT V_VENTES_MENSUELLES TO 'export_ventes.csv';]])
  DM_OBJ(l, "ETL", "Plateforme", "Intégrations", "ETL_STOCKS_QUOTIDIEN", "studio", [[-- chaque matin : valorisation des stocks Firebird
INSERT INTO DIM_ARTICLE SELECT ID, REFERENCE, 'GENERAL' FROM ARTICLE;
SELECT ENTREPOT_ID, SUM(QUANTITE) FROM STOCK GROUP BY ENTREPOT_ID;
JSON EXPORT STOCK TO 'stocks.json';]])
  DM_OBJ(l, "CONNECTEUR", "Plateforme", "Intégrations", "CNX_BANQUE", "studio", [[-- relevés bancaires déposés par la banque
FTP GET 'releves.csv' ON 'sftp.banque.exemple.test';
CSV IMPORT RELEVE_BANCAIRE FROM 'releves.csv';
EXEC SP_PAIEMENT_RAPPROCHER;]])
  DM_OBJ(l, "CONNECTEUR", "Plateforme", "Intégrations", "CNX_CRM", "studio", [[-- synchronisation des prospects du CRM
REST GET 'https://crm.exemple.test/api/prospects';
EXEC SP_CLIENT_CREER :nom, :email, :segment;]])
  DM_OBJ(l, "FICHIER", "Plateforme", "Fichiers", "releves.csv", "studio", "CSV IMPORT RELEVE_BANCAIRE FROM 'releves.csv';")
  DM_OBJ(l, "FICHIER", "Plateforme", "Fichiers", "export_ventes.csv", "studio", "CSV EXPORT V_VENTES_MENSUELLES TO 'export_ventes.csv';")
  DM_OBJ(l, "FICHIER", "Plateforme", "Fichiers", "stocks.json", "studio", "JSON EXPORT STOCK TO 'stocks.json';")
  && clés étrangères : la table visée est cherchée par son nom
  locale par_nom = {}
  pour chaque o dans l
    par_nom[majuscule(o.nom)] = o.cle
  suivant
  locale liens_ = {}
  pour chaque f dans fks
    si par_nom[majuscule(f.vers_nom)] <> nul
      inserer(liens_, {de = f.de, vers = par_nom[majuscule(f.vers_nom)], nature = "FK"})
    finsi
  suivant
  && descriptions courtes des nœuds sans code
  pour chaque o dans l
    si o.genre = "FICHIER"
      o.description = "Fichier échangé avec l'extérieur"
    finsi
  suivant
  requete("insert or replace into meta values ('entreprise', 'Hexalis Distribution')")
  IM_INTEGRER({genre = "Démonstration", chemin = "demo", dialecte = "tsql", module = "Démonstration", detail = "patrimoine fictif"}, l, cols, liens_)
  requete("update noeuds set nom = 'Hexalis Distribution', titre = 'Hexalis Distribution' where genre = 'ENTREPRISE'")
  && quelques documentations déjà rédigées
  requete("update noeuds set description = 'Émet la facture d''une commande validée : contrôles, délai de paiement selon le segment, TVA, écritures comptables.' where nom = 'SP_FACTURE_EMETTRE'")
retourner
