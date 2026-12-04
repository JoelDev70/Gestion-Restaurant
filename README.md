# Resto Gestion

Application Flutter de gestion de restaurant avec persistance SQLite Drift.

## Lancer l’application

```bash
flutter pub get
dart run build_runner build
flutter run
```

Le support Web utilise `web/sqlite3.wasm` et `web/drift_worker.js`, fournis
avec Drift 2.35.4. Lors d’une mise à jour de Drift, remplacez ces deux fichiers
par ceux de la même version.

## Comptes de démonstration

- Administrateur : `admin` / `Admin123!`
- Serveur : `serveur` / `Serveur123!`
- Cuisinier : `cuisinier` / `Cuisine123!`
- Caissier : `caissier` / `Caisse123!`
- Gestionnaire restaurant : `restaurant` / `Restaurant123!`
- Livreur : `livreur` / `Livreur123!`
- Client : `client` / `Client123!`

## Profils et fonctionnement local

Depuis l’écran de connexion, **Créer un compte** permet d’inscrire un client,
un restaurant (nom, adresse, téléphone et compte gestionnaire) ou un livreur
rattaché à un restaurant existant. Les comptes et données sont conservés dans
SQLite sur l’appareil ; l’application reste utilisable hors connexion. Il n’y a
pas de synchronisation entre plusieurs appareils sans API configurée.

Le gestionnaire ne voit que le catalogue, les commandes et les livreurs de son
restaurant. Il peut gérer ses catégories, produits, tailles et suppléments,
puis assigner une livraison prête à un livreur disponible. Le client choisit un
restaurant, passe une commande et suit son statut. Le livreur ne voit que les
livraisons qui lui sont assignées.

Les données initiales et les identifiants ci-dessus sont des données de
démonstration. Les mots de passe saisis sont stockés sous forme d’empreinte
locale ; cette authentification hors ligne ne remplace pas un service
d’authentification sécurisé pour un déploiement en production.
