# Tutoriel pratique : Virtual Knowledge Graph avec Ontop

Travaux pratiques d'environ 2 h sur l'accès virtuel aux données (OBDA) avec **Ontop**, appliqué à un portefeuille applicatif d'Architecture d'Entreprise. Les données restent dans PostgreSQL ; le graphe n'est **jamais matérialisé** : chaque requête SPARQL est réécrite en SQL à la volée.

Deux variantes partagent exactement les mêmes fichiers (ontologie, mapping, base) :

| | Variante A — avec Protégé | Variante B — sans Protégé |
|---|---|---|
| Interface | Protégé + plugin Ontop (onglets *Ontop Mappings* et *Ontop SPARQL*) | Navigateur web, endpoint SPARQL Ontop |
| Édition du mapping | Graphique, dans Protégé | Édition de `ontop/ea.obda`, puis redémarrage du conteneur |
| Docker lance | PostgreSQL seul | PostgreSQL + Ontop |
| Idéal pour | Comprendre et construire un mapping | Interroger vite, démos, environnements sans installation |

> **Point de vigilance.** Les versions de Protégé, du plugin Ontop et de l'image `ontop/ontop` évoluent. 
> Les commandes et menus ci-dessous sont à vérifier sur vos versions avant la séance, notamment les URL de l'interface web d'Ontop et 
> les fonctionnalités SPARQL supportées (voir l'exercice 6).

## 0. Prérequis

- Docker et Docker Compose v2
- Variante A : Protégé 5.6.x et le plugin Ontop correspondant (installation en section 2)
- Le driver JDBC PostgreSQL (`.jar`) à déposer dans `jdbc/` (voir `jdbc/LISEZ-MOI.txt`)

## 1. Contenu du projet

```
docker-compose.yml          db (toujours) ; ontop (profil "endpoint")
db/init.sql                 schéma + données du portefeuille applicatif
ontop/ea.ttl                ontologie (profil OWL 2 QL)
ontop/ea.obda               mapping Ontop
ontop/ea-docker.properties  connexion JDBC pour l'endpoint (hôte "db")
ontop/ea-protege.properties connexion JDBC pour Protégé (hôte "localhost")
jdbc/                       driver PostgreSQL
```

### Le modèle relationnel

`application` (statut `active` ou `legacy`, criticité de 1 à 5, équipe, hébergement), `team`, `host`, `capability` (hiérarchie via `parent_id`), `application_capability`, et `app_dependency` (dépendances `sync` ou `batch`).

### L'ontologie

Classes : `Application` (avec les sous-classes `ActiveApplication` et `LegacyApplication`), `Team`, `Capability`, `Host`.
Propriétés : `ownedBy`, `hostedOn`, `supportsCapability` (inverse de `supportedBy`), `subCapabilityOf`, et `dependsOn` avec ses sous-propriétés `dependsOnSync` et `dependsOnBatch`. Propriétés de données : `name`, `criticality`, `hostname`, `environment`, `location`.

Le mapping ne type **jamais** une ressource comme `Application` : il ne produit que `ActiveApplication` ou `LegacyApplication`. Le type `Application` est donc obtenu uniquement par **raisonnement** (exercice 3).

## 2. Démarrage

### Variante A — avec Protégé

```bash
docker compose up -d          # démarre uniquement PostgreSQL
docker compose ps             # attendre l'état "healthy"
```

1. Installer le plugin Ontop dans Protégé (*File > Check for plugins*, ou copie du `.jar` du plugin dans le dossier `plugins` de Protégé).
2. Déclarer le driver : dans les préférences de Protégé, section Ontop / JDBC, ajouter le `.jar` PostgreSQL placé dans `jdbc/`.
3. Ouvrir `ontop/ea.ttl` dans Protégé. Comme `ea.obda` porte le même nom de base dans le même dossier, le plugin charge le mapping associé ; sinon, le charger depuis l'onglet *Ontop Mappings*.
4. Dans l'onglet *Ontop Mappings*, renseigner la source de données avec les valeurs de `ontop/ea-protege.properties` (URL `jdbc:postgresql://localhost:5432/ea`, utilisateur `ea`, mot de passe `ea`, driver `org.postgresql.Driver`).
5. Dans l'onglet *Ontop SPARQL*, lancer les requêtes ci-dessous. Cocher/utiliser l'option d'affichage de la requête SQL générée quand elle est proposée.

### Variante B — sans Protégé

```bash
# le driver postgresql-*.jar doit être présent dans ./jdbc
docker compose --profile endpoint up -d
docker compose logs -f ontop      # attendre le démarrage de l'endpoint
```

Ouvrir <http://localhost:8080> : l'interface permet de saisir des requêtes SPARQL. Pour interroger en ligne de commande :

```bash
curl -s -H "Accept: application/sparql-results+json" \
  --data-urlencode 'query=SELECT * WHERE { ?s ?p ?o } LIMIT 5' \
  http://localhost:8080/sparql
```

En mode développement (`ONTOP_DEV_MODE=true`), l'image expose aussi des fonctions de diagnostic ; consultez la documentation de votre version pour l'accès à la réécriture SQL (équivalent du bouton de Protégé).

Après toute modification de `ea.ttl` ou `ea.obda` : `docker compose restart ontop`.

Arrêt et nettoyage : `docker compose --profile endpoint down -v`.

## 3. Exercices

Préfixes à déclarer pour toutes les requêtes (certaines interfaces les préremplissent) :

```sparql
PREFIX : <http://example.org/ea#>
PREFIX data: <http://example.org/ea/data/>
PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
```

### Exercice 1 — Explorer la source

Se connecter à la base : `docker exec -it ea-postgres psql -U ea -d ea`, puis `\dt`, `SELECT * FROM application;`, `SELECT * FROM app_dependency;`.
**Question :** que représentent les colonnes `lifecycle_status` et `dep_type` ? Comment seraient-elles modélisées dans un graphe ?

### Exercice 2 — Première requête virtuelle

```sparql
SELECT ?app ?nom ?crit WHERE {
  ?app :name ?nom ; :criticality ?crit .
} ORDER BY DESC(?crit)
```

**Résultat attendu :** à vérifier
**Question :** quelle table SQL a été interrogée ? Observez la requête SQL générée.

### Exercice 3 — Raisonnement sur les classes

```sparql
SELECT ?app ?nom WHERE { ?app a :Application ; :name ?nom }
```

**Résultat attendu :** expliquez ce que vous trouvez
**Question :** comment Ontop a-t-il combiné les mappings `application-active` et `application-legacy` ? Où apparaît le `UNION` dans le SQL ?

### Exercice 4 — Hiérarchie de propriétés

```sparql
SELECT ?source ?cible WHERE { ?source :dependsOn ?cible }
```

**Résultat attendu :** expliquez ce que vous trouvez
Comparez avec `:dependsOnSync` (4 couples), puis avec `:dependsOnBatch` (4 couples).

### Exercice 5 — Propriété inverse

```sparql
SELECT ?cap ?app WHERE { ?cap :supportedBy ?app }
```

**Résultat attendu :** expliquez ce que vous trouvez

### Exercice 6 — Analyse d'impact

Quelles applications seraient indirectement touchées par une panne de l'Entrepôt de données ?

```sparql
SELECT DISTINCT ?impactee ?nom WHERE {
  ?directe :dependsOn data:app/4 .
  ?impactee :dependsOn ?directe ;
            :name ?nom .
}
```

**Résultat attendu (deuxième niveau) :expliquez ce que vous trouvez

**Pour aller plus loin :** essayez la fermeture transitive avec un chemin de propriété (`:dependsOn+`). 
**Le support de ce type de chemin varie selon la version d'Ontop ; vérifiez-le dans la documentation et notez le comportement observé. Pourquoi la fermeture transitive est-elle difficile à réécrire en SQL ?

### Exercice 7 — Agrégation et jointure entre domaines

Nombre d'applications par équipe, avec les applications legacy :

```sparql
SELECT ?equipe (COUNT(?app) AS ?nb) WHERE {
  ?app :ownedBy ?e .
  ?e :name ?equipe .
} GROUP BY ?equipe ORDER BY DESC(?nb)
```

**Résultat attendu :** expliquez ce que vous trouvez

Variante : applications legacy hébergées en production sur Paris.

```sparql
SELECT ?nom ?host WHERE {
  ?app a :LegacyApplication ; :name ?nom ; :hostedOn ?h .
  ?h :hostname ?host ; :environment "production" ; :location "Paris DC1" .
}
```

### Exercice 8 — La preuve que le graphe est virtuel

1. Lancer la requête de l'exercice 2 et noter le résultat.
2. Modifier la base :
   ```bash
   docker exec -it ea-postgres psql -U ea -d ea -c "UPDATE application SET criticality = 5 WHERE id = 7;"
   ```
3. Relancer **la même requête SPARQL**, sans rien recharger : la criticité du Tableau de bord direction passe à 5.
**Question :** que se serait-il passé avec un graphe matérialisé (triplestore) ?
**Quels sont les avantages et limites de chaque approche (fraîcheur, performance, coût de synchronisation) ?

### Exercice 9 — Étendre le mapping

Ajouter la classe `CriticalApplication` (sous-classe de `Application`) peuplée par les applications de criticité ≥ 4.

1. Dans `ea.ttl` : déclarer la classe et son `rdfs:subClassOf :Application`.
2. Dans le mapping (Protégé, onglet *Ontop Mappings*, ou `ea.obda` en variante B) :
   ```
   mappingId	application-critical
   target		data:app/{id} a :CriticalApplication .
   source		SELECT id FROM application WHERE criticality >= 4
   ```
3. Variante B : `docker compose restart ontop`.
4. Vérifier avec `SELECT ?app WHERE { ?app a :CriticalApplication }`.
**Résultat attendu (avant l'exercice 8) :** à vérifier

### Exercice 10 — Pour aller plus loin (optionnel)

- Ajouter une propriété `:hasLifecycle` à partir de `lifecycle_status`.
- Mapper la hiérarchie des capacités et retrouver toutes les applications qui supportent une sous-capacité de « Gestion commerciale ».
- Comparer avec une matérialisation (commande `ontop materialize`) et discuter.

## 4. Pistes de discussion pédagogique

- Ontologie, mapping et source : qui possède quoi ? Qui doit modifier quoi quand le schéma SQL change ?
- Pourquoi OWL 2 QL est-il le profil adapté à la réécriture de requêtes ? Quels axiomes seraient hors périmètre (cardinalités, transitivité, etc.) ?
- Gouvernance : un mapping est-il un artefact d'architecture à versionner et à revoir ?

## 5. Dépannage

- **Ontop ne démarre pas / erreur de driver** : vérifier la présence du `.jar` PostgreSQL dans `jdbc/` et la valeur de `jdbc.driver`.
- **Connexion refusée depuis Protégé** : la base doit être « healthy » et le port 5432 libre sur la machine.
- **Résultats vides** : vérifier que les préfixes `:` et `data:` correspondent à ceux du mapping.
- **Modification non prise en compte (variante B)** : les fichiers sont lus au démarrage, redémarrer le conteneur.
