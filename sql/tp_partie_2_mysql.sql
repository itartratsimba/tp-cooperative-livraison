-- TP partie 2 - Coopérative de livraison
-- MySQL 8+ / MariaDB récent
--
-- Hypothèses retenues :
-- 1. Une ligne de "tournee" représente une tournée complète ALLER + RETOUR.
-- 2. trajet.distance_km contient la distance totale de la tournée.
--    Si la distance connue est seulement celle de l'aller, utiliser 2 * distance_km.
-- 3. bénéfice = recette - carburant (le salaire n'est pas déduit).
-- 4. Les dates de début et de fin des pannes sont incluses.
-- 5. Pour le salaire, une moto est affectée à un seul livreur pour une journée.

CREATE DATABASE IF NOT EXISTS cooperative_livraison
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE cooperative_livraison;

CREATE TABLE moto (
    id INT AUTO_INCREMENT PRIMARY KEY,
    immatriculation VARCHAR(30) NOT NULL UNIQUE,
    versement_min DECIMAL(12, 2) NOT NULL DEFAULT 0
);

CREATE TABLE livreur (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    telephone VARCHAR(30)
);

CREATE TABLE depot (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL
);

CREATE TABLE zone_livraison (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL
);

CREATE TABLE trajet (
    id INT AUTO_INCREMENT PRIMARY KEY,
    depot_id INT NOT NULL,
    zone_id INT NOT NULL,
    distance_km DECIMAL(8, 2) NOT NULL,
    CONSTRAINT uq_trajet UNIQUE (depot_id, zone_id),
    CONSTRAINT fk_trajet_depot FOREIGN KEY (depot_id)
        REFERENCES depot(id),
    CONSTRAINT fk_trajet_zone FOREIGN KEY (zone_id)
        REFERENCES zone_livraison(id),
    CONSTRAINT chk_trajet_distance CHECK (distance_km > 0)
);

CREATE TABLE tournee (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    trajet_id INT NOT NULL,
    moto_id INT NOT NULL,
    livreur_id INT NOT NULL,
    date_debut DATETIME NOT NULL,
    date_fin DATETIME NOT NULL,
    recette DECIMAL(12, 2) NOT NULL DEFAULT 0,
    carburant DECIMAL(12, 2) NOT NULL DEFAULT 0,
    CONSTRAINT fk_tournee_trajet FOREIGN KEY (trajet_id)
        REFERENCES trajet(id),
    CONSTRAINT fk_tournee_moto FOREIGN KEY (moto_id)
        REFERENCES moto(id),
    CONSTRAINT fk_tournee_livreur FOREIGN KEY (livreur_id)
        REFERENCES livreur(id),
    CONSTRAINT chk_tournee_dates CHECK (date_fin > date_debut),
    CONSTRAINT chk_tournee_recette CHECK (recette >= 0),
    CONSTRAINT chk_tournee_carburant CHECK (carburant >= 0),
    INDEX idx_tournee_date (date_debut),
    INDEX idx_tournee_moto (moto_id),
    INDEX idx_tournee_livreur (livreur_id)
);

CREATE TABLE panne (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    moto_id INT NOT NULL,
    date_debut DATE NOT NULL,
    date_fin DATE NULL,
    motif VARCHAR(255),
    CONSTRAINT fk_panne_moto FOREIGN KEY (moto_id)
        REFERENCES moto(id),
    CONSTRAINT chk_panne_dates CHECK (
        date_fin IS NULL OR date_fin >= date_debut
    ),
    INDEX idx_panne_dates (date_debut, date_fin)
);

-- Paramètres utilisés pour les NOUVEAUX calculs de salaire.
CREATE TABLE parametre_salaire (
    id TINYINT PRIMARY KEY,
    taux_faible DECIMAL(5, 2) NOT NULL,
    taux_fort DECIMAL(5, 2) NOT NULL
);

-- Salaires validés : les valeurs appliquées sont conservées.
-- Une modification des paramètres ne change donc pas les anciens salaires.
CREATE TABLE salaire_journalier (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    date_jour DATE NOT NULL,
    moto_id INT NOT NULL,
    livreur_id INT NOT NULL,
    total_recette DECIMAL(12, 2) NOT NULL,
    versement_min_applique DECIMAL(12, 2) NOT NULL,
    taux_applique DECIMAL(5, 2) NOT NULL,
    montant_salaire DECIMAL(12, 2) NOT NULL,
    date_calcul TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_salaire_jour UNIQUE (date_jour, moto_id, livreur_id),
    CONSTRAINT fk_salaire_moto FOREIGN KEY (moto_id)
        REFERENCES moto(id),
    CONSTRAINT fk_salaire_livreur FOREIGN KEY (livreur_id)
        REFERENCES livreur(id)
);

-- ==========================================================
-- DONNÉES DE TEST
-- ==========================================================

INSERT INTO moto (immatriculation, versement_min) VALUES
    ('1234 TAA', 100000),
    ('5678 TBB', 120000);

INSERT INTO livreur (nom, telephone) VALUES
    ('Rakoto', '0340000001'),
    ('Rasoa', '0340000002');

INSERT INTO depot (nom) VALUES
    ('Dépôt Analakely');

INSERT INTO zone_livraison (nom) VALUES
    ('Ivandry'),
    ('Ankadimbahoaka');

-- Distances totales ALLER + RETOUR.
INSERT INTO trajet (depot_id, zone_id, distance_km) VALUES
    (1, 1, 17.00),
    (1, 2, 10.00);

INSERT INTO tournee (
    trajet_id, moto_id, livreur_id,
    date_debut, date_fin, recette, carburant
) VALUES
    (1, 1, 1, '2026-12-01 08:00:00', '2026-12-01 10:00:00', 80000, 15000),
    (2, 1, 1, '2026-12-01 13:00:00', '2026-12-01 15:00:00', 50000, 10000),
    (1, 2, 2, '2026-12-01 08:30:00', '2026-12-01 10:30:00', 70000, 20000),
    (1, 1, 2, '2026-12-02 08:00:00', '2026-12-02 10:00:00', 60000, 10000),
    (1, 2, 1, '2026-12-02 08:00:00', '2026-12-02 10:00:00', 150000, 25000);

INSERT INTO panne (moto_id, date_debut, date_fin, motif) VALUES
    (1, '2026-12-03', '2026-12-05', 'Panne moteur'),
    (2, '2026-11-28', '2026-12-02', 'Panne électrique');

INSERT INTO parametre_salaire (id, taux_faible, taux_fort) VALUES
    (1, 8.00, 25.00);

-- ==========================================================
-- 1. LISTE PAR JOUR DES MOTOS ET DU LIVREUR
-- ==========================================================

SELECT
    DATE(t.date_debut) AS jour,
    m.id AS moto_id,
    m.immatriculation,
    l.id AS livreur_id,
    l.nom AS livreur,
    SUM(tr.distance_km) AS kilometres,
    SUM(t.recette) AS recette,
    SUM(t.carburant) AS carburant
FROM tournee t
JOIN moto m ON m.id = t.moto_id
JOIN livreur l ON l.id = t.livreur_id
JOIN trajet tr ON tr.id = t.trajet_id
GROUP BY
    DATE(t.date_debut),
    m.id, m.immatriculation,
    l.id, l.nom
ORDER BY jour, m.immatriculation;

-- ==========================================================
-- 2. BÉNÉFICE TOTAL PAR MOTO
-- ==========================================================

SELECT
    m.id AS moto_id,
    m.immatriculation,
    COALESCE(SUM(t.recette), 0) AS recette_totale,
    COALESCE(SUM(t.carburant), 0) AS carburant_total,
    COALESCE(SUM(t.recette - t.carburant), 0) AS benefice_total
FROM moto m
LEFT JOIN tournee t ON t.moto_id = m.id
GROUP BY m.id, m.immatriculation
ORDER BY m.id;

-- ==========================================================
-- 3. BÉNÉFICE TOTAL PAR JOUR
-- ==========================================================

SELECT
    DATE(date_debut) AS jour,
    SUM(recette) AS recette_totale,
    SUM(carburant) AS carburant_total,
    SUM(recette - carburant) AS benefice_total
FROM tournee
GROUP BY DATE(date_debut)
ORDER BY jour;

-- ==========================================================
-- 4. TOURNÉE(S) LA/LES PLUS RENTABLE(S) DE CHAQUE JOUR
-- RANK() conserve les éventuelles égalités.
-- Pour un top 3, remplacer "rang = 1" par "rang <= 3".
-- ==========================================================

WITH profit_tournee AS (
    SELECT
        t.id,
        DATE(t.date_debut) AS jour,
        t.moto_id,
        t.livreur_id,
        t.recette - t.carburant AS benefice
    FROM tournee t
),nclassement AS (
    SELECT
        p.*,
        RANK() OVER (
            PARTITION BY jour
            ORDER BY benefice DESC
        ) AS rang
    FROM profit_tournee p
)
SELECT
    c.jour,
    c.id AS tournee_id,
    m.immatriculation,
    l.nom AS livreur,
    c.benefice
FROM classement c
JOIN moto m ON m.id = c.moto_id
JOIN livreur l ON l.id = c.livreur_id
WHERE c.rang = 1
ORDER BY c.jour, c.id;

-- ==========================================================
-- 5. MOTOS DISPONIBLES À UNE DATE DONNÉE
-- Exemple : 2026-12-03. Ici, "disponible" signifie "pas en panne".
-- ==========================================================

SELECT m.id, m.immatriculation
FROM moto m
WHERE NOT EXISTS (
    SELECT 1
    FROM panne p
    WHERE p.moto_id = m.id
      AND p.date_debut <= '2026-12-03'
      AND (p.date_fin IS NULL OR p.date_fin >= '2026-12-03')
)
ORDER BY m.id;

-- ==========================================================
-- 6. TAUX DE PANNE PAR MOIS ET PAR MOTO
-- Taux = nombre de jours de panne du mois / 25 * 100.
-- Le calendrier est généré pour 2026 ; adapter les deux dates.
-- COUNT(DISTINCT ...) évite les doublons si des pannes se chevauchent.
-- ==========================================================

WITH RECURSIVE jours (jour) AS (
    SELECT DATE('2026-01-01')
    UNION ALL
    SELECT jour + INTERVAL 1 DAY
    FROM jours
    WHERE jour < DATE('2026-12-31')
)
SELECT
    m.id AS moto_id,
    m.immatriculation,
    DATE_FORMAT(j.jour, '%Y-%m') AS mois,
    COUNT(
        DISTINCT CASE WHEN p.id IS NOT NULL THEN j.jour END
    ) AS jours_panne,
    ROUND(
        100 * COUNT(
            DISTINCT CASE WHEN p.id IS NOT NULL THEN j.jour END
        ) / 25,
        2
    ) AS taux_panne_pourcentage
FROM jours j
CROSS JOIN moto m
LEFT JOIN panne p
    ON p.moto_id = m.id
   AND j.jour BETWEEN p.date_debut
                  AND COALESCE(p.date_fin, CURDATE())
GROUP BY
    m.id,
    m.immatriculation,
    DATE_FORMAT(j.jour, '%Y-%m')
ORDER BY mois, m.id;

-- ==========================================================
-- 7. CALCUL DU SALAIRE JOURNALIER DE CHAQUE LIVREUR
-- Cette requête sert d'aperçu avant validation.
-- ==========================================================

WITH totaux AS (
    SELECT
        DATE(t.date_debut) AS jour,
        t.moto_id,
        t.livreur_id,
        SUM(t.recette) AS total_recette
    FROM tournee t
    GROUP BY
        DATE(t.date_debut),
        t.moto_id,
        t.livreur_id
),
calcul AS (
    SELECT
        x.*,
        m.versement_min,
        CASE
            WHEN x.total_recette >= m.versement_min
                THEN p.taux_fort
            ELSE p.taux_faible
        END AS taux_applique
    FROM totaux x
    JOIN moto m ON m.id = x.moto_id
    CROSS JOIN parametre_salaire p
    WHERE p.id = 1
)
SELECT
    c.jour,
    l.nom AS livreur,
    m.immatriculation,
    c.total_recette,
    c.versement_min,
    c.taux_applique,
    ROUND(c.total_recette * c.taux_applique / 100, 2) AS salaire
FROM calcul c
JOIN moto m ON m.id = c.moto_id
JOIN livreur l ON l.id = c.livreur_id
ORDER BY c.jour, l.nom;

-- Exemple de validation/enregistrement des salaires du 2026-12-01.
-- À exécuter au moment de clôturer la journée, pas à chaque affichage.
INSERT INTO salaire_journalier (
    date_jour,
    moto_id,
    livreur_id,
    total_recette,
    versement_min_applique,
    taux_applique,
    montant_salaire
)
SELECT
    jour,
    moto_id,
    livreur_id,
    total_recette,
    versement_min,
    taux_applique,
    ROUND(total_recette * taux_applique / 100, 2)
FROM (
    SELECT
        x.jour,
        x.moto_id,
        x.livreur_id,
        x.total_recette,
        m.versement_min,
        CASE
            WHEN x.total_recette >= m.versement_min
                THEN p.taux_fort
            ELSE p.taux_faible
        END AS taux_applique
    FROM (
        SELECT
            DATE(date_debut) AS jour,
            moto_id,
            livreur_id,
            SUM(recette) AS total_recette
        FROM tournee
        GROUP BY DATE(date_debut), moto_id, livreur_id
    ) x
    JOIN moto m ON m.id = x.moto_id
    CROSS JOIN parametre_salaire p
    WHERE p.id = 1
) calcul
WHERE jour = '2026-12-01';

-- Vérification de la conservation des anciens salaires :
SELECT *
FROM salaire_journalier
WHERE date_jour = '2026-12-01';

UPDATE parametre_salaire
SET taux_faible = 10.00, taux_fort = 30.00
WHERE id = 1;

-- Les montants ci-dessous doivent rester identiques : 32500 et 5600.
SELECT *
FROM salaire_journalier
WHERE date_jour = '2026-12-01';

-- Remettre les paramètres initiaux si nécessaire.
UPDATE parametre_salaire
SET taux_faible = 8.00, taux_fort = 25.00
WHERE id = 1;