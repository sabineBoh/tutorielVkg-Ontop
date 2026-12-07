-- Schéma relationnel "portefeuille applicatif" (contexte Architecture d'Entreprise)

CREATE TABLE team (
    id   INTEGER PRIMARY KEY,
    name VARCHAR(100) NOT NULL
);

CREATE TABLE capability (
    id        INTEGER PRIMARY KEY,
    name      VARCHAR(100) NOT NULL,
    parent_id INTEGER REFERENCES capability(id)
);

CREATE TABLE host (
    id          INTEGER PRIMARY KEY,
    hostname    VARCHAR(100) NOT NULL,
    environment VARCHAR(20)  NOT NULL,
    location    VARCHAR(100)
);

CREATE TABLE application (
    id               INTEGER PRIMARY KEY,
    name             VARCHAR(100) NOT NULL,
    lifecycle_status VARCHAR(20)  NOT NULL,   -- 'active' | 'legacy'
    criticality      INTEGER      NOT NULL,   -- 1 (faible) à 5 (vitale)
    team_id          INTEGER REFERENCES team(id),
    host_id          INTEGER REFERENCES host(id)
);

CREATE TABLE application_capability (
    application_id INTEGER REFERENCES application(id),
    capability_id  INTEGER REFERENCES capability(id),
    PRIMARY KEY (application_id, capability_id)
);

CREATE TABLE app_dependency (
    source_app_id INTEGER REFERENCES application(id),
    target_app_id INTEGER REFERENCES application(id),
    dep_type      VARCHAR(10) NOT NULL,       -- 'sync' | 'batch'
    PRIMARY KEY (source_app_id, target_app_id)
);

INSERT INTO team VALUES
 (1,'Pôle Finance'), (2,'Pôle Clients'), (3,'Plateforme & Infra'), (4,'Data & Analytique');

INSERT INTO capability VALUES
 (1,'Gestion commerciale',NULL),
 (2,'Facturation',1),
 (3,'Gestion de la relation client',1),
 (4,'Pilotage financier',NULL),
 (5,'Comptabilité',4),
 (6,'Reporting',4);

INSERT INTO host VALUES
 (1,'srv-erp-01','production','Paris DC1'),
 (2,'srv-crm-01','production','Paris DC1'),
 (3,'srv-bi-01','production','Lyon DC2'),
 (4,'srv-legacy-01','production','Paris DC1'),
 (5,'srv-test-01','test','Lyon DC2');

INSERT INTO application VALUES
 (1,'ERP Finance','active',5,1,1),
 (2,'CRM Clients','active',4,2,2),
 (3,'Portail Client','active',3,2,2),
 (4,'Entrepôt de données','active',4,4,3),
 (5,'Outil de facturation v1','legacy',3,1,4),
 (6,'Comptabilité analytique','legacy',2,1,4),
 (7,'Tableau de bord direction','active',2,4,3),
 (8,'Plateforme API','active',5,3,2);

INSERT INTO application_capability VALUES
 (1,5),(1,2),(2,3),(3,3),(4,6),(5,2),(6,5),(7,6),(8,3);

INSERT INTO app_dependency VALUES
 (3,2,'sync'),(3,8,'sync'),(2,8,'sync'),(7,4,'sync'),
 (5,1,'batch'),(6,1,'batch'),(1,4,'batch'),(2,4,'batch');
