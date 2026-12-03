-- Base de donnees de la cooperative (MySQL / MariaDB)
CREATE DATABASE cooperative_livraison;
USE cooperative_livraison;

-- Tables
CREATE TABLE motos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    immatriculation VARCHAR(20) NOT NULL,
    versement_minimum DECIMAL(10,2) NOT NULL
);

CREATE TABLE livreurs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL
);

-- La distance indiquee est celle de l'aller-retour.
CREATE TABLE zones (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    distance_km DECIMAL(6,2) NOT NULL
);

CREATE TABLE tournees (
    id INT AUTO_INCREMENT PRIMARY KEY,
    moto_id INT NOT NULL,
    livreur_id INT NOT NULL,
    zone_id INT NOT NULL,
    debut DATETIME NOT NULL,
    fin DATETIME NOT NULL,
    recette DECIMAL(10,2) NOT NULL,
    carburant DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (moto_id) REFERENCES motos(id),
    FOREIGN KEY (livreur_id) REFERENCES livreurs(id),
    FOREIGN KEY (zone_id) REFERENCES zones(id)
);

CREATE TABLE pannes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    moto_id INT NOT NULL,
    debut DATE NOT NULL,
    fin DATE,
    FOREIGN KEY (moto_id) REFERENCES motos(id)
);

-- Les valeurs du salaire sont conservees dans salaires:
-- changer les taux ne modifie donc pas les anciens salaires.
CREATE TABLE parametres_salaire (
    id INT PRIMARY KEY,
    taux_bas DECIMAL(5,2) NOT NULL,
    taux_haut DECIMAL(5,2) NOT NULL
);

CREATE TABLE salaires (
    jour DATE NOT NULL,
    moto_id INT NOT NULL,
    livreur_id INT NOT NULL,
    versement DECIMAL(10,2) NOT NULL,
    taux_applique DECIMAL(5,2) NOT NULL,
    montant DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (jour, moto_id),
    FOREIGN KEY (moto_id) REFERENCES motos(id),
    FOREIGN KEY (livreur_id) REFERENCES livreurs(id)
);

-- Donnees de test
INSERT INTO motos VALUES
    (1, 'MOTO-001', 50000),
    (2, 'MOTO-002', 40000),
    (3, 'MOTO-003', 45000);

INSERT INTO livreurs VALUES
    (1, 'Rakoto Jean'),
    (2, 'Rabe Marie'),
    (3, 'Andry Paul');

INSERT INTO zones VALUES
    (1, 'Analakely', 12),
    (2, 'Ivandry', 24);

INSERT INTO tournees VALUES
    (1, 1, 1, 1, '2026-12-01 08:00:00', '2026-12-01 09:00:00', 35000, 7000),
    (2, 1, 1, 2, '2026-12-01 10:00:00', '2026-12-01 12:00:00', 30000, 9000),
    (3, 2, 2, 1, '2026-12-01 08:30:00', '2026-12-01 09:30:00', 30000, 8000),
    (4, 1, 1, 2, '2026-12-02 08:00:00', '2026-12-02 10:00:00', 120000, 15000),
    (5, 2, 2, 1, '2026-12-02 09:00:00', '2026-12-02 10:00:00', 50000, 12000);

INSERT INTO pannes VALUES
    (1, 3, '2026-12-02', '2026-12-03');

INSERT INTO parametres_salaire VALUES (1, 8, 25);

-- Calculer et enregistrer les salaires apres avoir saisi les tournees du jour.
INSERT INTO salaires (jour, moto_id, livreur_id, versement, taux_applique, montant)
SELECT
    DATE(t.debut),
    t.moto_id,
    t.livreur_id,
    SUM(t.recette),
    IF(SUM(t.recette) >= m.versement_minimum, p.taux_haut, p.taux_bas),
    ROUND(SUM(t.recette) *
        IF(SUM(t.recette) >= m.versement_minimum, p.taux_haut, p.taux_bas) / 100, 2)
FROM tournees t
JOIN motos m ON m.id = t.moto_id
JOIN parametres_salaire p ON p.id = 1
GROUP BY DATE(t.debut), t.moto_id, t.livreur_id;

-- Pour changer les taux a l'avenir, modifier les parametres.
-- Les salaires deja enregistres dans salaires ne changent pas.
-- UPDATE parametres_salaire SET taux_bas = 10, taux_haut = 30 WHERE id = 1;

-- 1. Liste par jour : motos, livreurs, kilometres, recettes et carburant
SELECT
    DATE(t.debut) AS jour,
    m.immatriculation AS moto,
    l.nom AS livreur,
    SUM(z.distance_km) AS kilometres,
    SUM(t.recette) AS recette,
    SUM(t.carburant) AS carburant
FROM tournees t
JOIN motos m ON m.id = t.moto_id
JOIN livreurs l ON l.id = t.livreur_id
JOIN zones z ON z.id = t.zone_id
GROUP BY DATE(t.debut), m.id, l.id;

-- 2. Benefice total par moto
SELECT m.immatriculation, SUM(t.recette - t.carburant) AS benefice
FROM motos m
JOIN tournees t ON t.moto_id = m.id
GROUP BY m.id;

-- 3. Benefice total par jour
SELECT DATE(debut) AS jour, SUM(recette - carburant) AS benefice
FROM tournees
GROUP BY DATE(debut);

-- 4. Tournees les plus rentables de chaque jour
SELECT t.*, (t.recette - t.carburant) AS benefice
FROM tournees t
WHERE t.recette - t.carburant = (
    SELECT MAX(t2.recette - t2.carburant)
    FROM tournees t2
    WHERE DATE(t2.debut) = DATE(t.debut)
);

-- 5. Motos disponibles a la date indiquee
SET @date = '2026-12-02';

SELECT m.*
FROM motos m
WHERE m.id NOT IN (
    SELECT p.moto_id
    FROM pannes p
    WHERE @date BETWEEN p.debut AND IFNULL(p.fin, '9999-12-31')
);

-- 6. Taux de panne du mois (jours en panne / 25 jours x 100)
SET @mois = '2026-12-01';

SELECT
    m.immatriculation,
    ROUND(
        IFNULL(SUM(
            DATEDIFF(
                LEAST(IFNULL(p.fin, LAST_DAY(@mois)), LAST_DAY(@mois)),
                GREATEST(p.debut, @mois)
            ) + 1
        ), 0) / 25 * 100,
        2
    ) AS taux_panne_pourcent
FROM motos m
LEFT JOIN pannes p
    ON p.moto_id = m.id
   AND p.debut <= LAST_DAY(@mois)
   AND IFNULL(p.fin, '9999-12-31') >= @mois
GROUP BY m.id;

-- 7. Salaire journalier de chaque livreur
SELECT s.jour, l.nom AS livreur, s.versement, s.taux_applique, s.montant AS salaire
FROM salaires s
JOIN livreurs l ON l.id = s.livreur_id
ORDER BY s.jour, l.nom;
