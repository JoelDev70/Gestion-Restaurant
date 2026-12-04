# RÔLE ET MISSION

Agis comme un développeur senior Flutter spécialisé dans la conception d'applications professionnelles, la gestion de restaurants et l'architecture logicielle.

Ta mission est de concevoir et développer de A à Z une application complète de gestion des commandes d'un restaurant, avec une interface moderne, intuitive, élégante et professionnelle.

L'application doit être réellement fonctionnelle, et non une simple maquette visuelle.

# 1. OBJECTIF DU PROJET

Développer un système permettant à un restaurant de gérer efficacement :
- Les commandes des clients.
- Les menus et les catégories de plats.
- Les tables et les réservations.
- La préparation des commandes en cuisine.
- Les paiements et les factures.
- Les utilisateurs et leurs rôles.
- Les statistiques et les rapports d'activité.

L'application doit simplifier le travail du personnel et améliorer le suivi des commandes, depuis leur création jusqu'à leur livraison ou leur paiement.

# 2. TECHNOLOGIES À UTILISER

- Framework : Flutter.
- Langage : Dart.
- Architecture : Clean Architecture avec séparation claire des responsabilités.
- Gestion d'état : Riverpod.
- Navigation : GoRouter.
- Persistance locale : SQLite avec Drift ou une solution adaptée.
- Backend : prévoir une architecture évolutive permettant une connexion ultérieure à une API REST.
- Graphiques : utiliser une bibliothèque Flutter adaptée.
- Interface : Material 3 avec une personnalisation professionnelle.

Choisis des dépendances stables et compatibles entre elles. Évite les bibliothèques obsolètes.

# 3. GESTION DES UTILISATEURS ET DES RÔLES

Prévoir un système d'authentification avec différents profils :

**Administrateur**
- Accès complet à l'application.
- Gestion des utilisateurs.
- Gestion des menus et des prix.
- Consultation des commandes.
- Gestion des stocks.
- Consultation des statistiques.
- Configuration du restaurant.

**Réceptionniste / Serveur**
- Création des commandes.
- Attribution des tables.
- Consultation des commandes.
- Modification des commandes selon les permissions.
- Suivi des paiements.

**Cuisinier**
- Consultation des commandes envoyées en cuisine.
- Acceptation des commandes.
- Mise à jour des statuts de préparation.
- Signalement des commandes prêtes.

**Caissier**
- Consultation des commandes à payer.
- Enregistrement des paiements.
- Génération des reçus.
- Consultation de l'historique des transactions.

Chaque utilisateur doit avoir accès uniquement aux fonctionnalités autorisées par son rôle.

# 4. TABLEAU DE BORD

Créer un dashboard professionnel contenant :
- Nombre total de commandes du jour.
- Commandes en attente.
- Commandes en préparation.
- Commandes terminées.
- Chiffre d'affaires journalier.
- Nombre de tables occupées et disponibles.
- Plats les plus commandés.
- Graphique des ventes.
- Activité récente.

Les données doivent être dynamiques et provenir de la base de données.

# 5. GESTION DES COMMANDES

Créer un module complet de gestion des commandes.

Fonctionnalités :
- Créer une nouvelle commande.
- Sélectionner une table.
- Ajouter plusieurs plats et boissons.
- Modifier les quantités.
- Ajouter des remarques particulières.
- Calculer automatiquement les sous-totaux.
- Calculer le montant total.
- Appliquer éventuellement une réduction.
- Supprimer un article avant validation.
- Enregistrer et suivre la commande.

Prévoir plusieurs types de commandes :
- Sur place.
- À emporter.
- Livraison.

Chaque commande doit avoir un numéro unique et un statut.

Statuts possibles :
- En attente.
- Confirmée.
- En préparation.
- Prête.
- Servie / Livrée.
- Annulée.
- Payée.

Gérer correctement les transitions entre les statuts et éviter les incohérences.

# 6. MODULE CUISINE

Créer une interface spécifique pour la cuisine.

Elle doit afficher les commandes sous forme de cartes organisées selon leur statut.

Chaque carte doit présenter :
- Numéro de commande.
- Heure de réception.
- Table ou type de commande.
- Liste des plats.
- Quantités.
- Instructions particulières.

Le cuisinier doit pouvoir faire évoluer le statut :
En attente → En préparation → Prête.

L'interface doit être simple, lisible et adaptée à une utilisation sur tablette.

# 7. GESTION DES MENUS ET DES PLATS

Créer un module permettant de :
- Ajouter un plat.
- Modifier un plat.
- Supprimer ou désactiver un plat.
- Définir son prix.
- Ajouter une description.
- Associer une catégorie.
- Définir sa disponibilité.
- Gérer les boissons et les accompagnements.

Catégories simulées :
- Entrées.
- Plats principaux.
- Desserts.
- Boissons.
- Accompagnements.

# 8. GESTION DES TABLES

Créer un module de gestion des tables avec :
- Numéro de table.
- Capacité.
- Statut : libre, occupée ou réservée.
- Commande associée.
- Possibilité de libérer une table après le service et le paiement.

Présenter les tables avec une interface visuelle claire.

# 9. GESTION DES PAIEMENTS

Prévoir plusieurs moyens de paiement :
- Espèces.
- Mobile Money.
- Carte bancaire.

Fonctionnalités :
- Enregistrer un paiement.
- Calculer le montant restant.
- Gérer les paiements partiels.
- Consulter l'historique des paiements.
- Générer un reçu avec les informations du restaurant, les articles, les quantités et le montant total.

Les paiements doivent être simulés. Aucun véritable transfert d'argent ne doit être effectué.

# 10. GESTION DES STOCKS

Prévoir un module simple de gestion des stocks :
- Liste des ingrédients.
- Quantités disponibles.
- Unités de mesure.
- Seuil d'alerte.
- Entrées et sorties de stock.
- Alertes lorsque le stock devient insuffisant.

Prévoir une structure permettant de relier les plats aux ingrédients pour faciliter une éventuelle déduction automatique des stocks.

# 11. GESTION DES RAPPORTS

Créer un espace de statistiques avec :
- Chiffre d'affaires par jour, semaine et mois.
- Nombre de commandes.
- Plats les plus vendus.
- Modes de paiement utilisés.
- Commandes annulées.
- Historique des ventes.

Ajouter des graphiques lisibles et des filtres par période.

# 12. DESIGN ET EXPÉRIENCE UTILISATEUR

Je veux une interface moderne, élégante et professionnelle, comparable aux logiciels commerciaux de gestion de restaurant.

Directives :
- Design Material 3 personnalisé.
- Palette de couleurs harmonieuse.
- Navigation intuitive.
- Sidebar sur les écrans larges.
- Navigation adaptée sur mobile.
- Cartes avec coins légèrement arrondis.
- Icônes cohérentes.
- Typographie professionnelle.
- Animations discrètes.
- États de chargement.
- Messages de confirmation.
- Gestion des erreurs.
- États vides lorsqu'aucune donnée n'existe.

L'application doit être responsive et adaptée aux smartphones, tablettes et ordinateurs.

# 13. IMAGES ET DONNÉES DE DÉMONSTRATION

IMPORTANT : Pour les images, utilise exclusivement des images simulées ou des ressources libres de démonstration.

Ne demande aucune image à l'utilisateur.

Pour les plats et boissons :
- Utilise des images de démonstration pertinentes.
- Prévois des placeholders locaux si une image ne peut pas être chargée.
- Évite les images cassées.
- Centralise les chemins des images pour faciliter leur remplacement.

Génère également des données fictives réalistes :
- Au moins 15 plats.
- Plusieurs catégories.
- Au moins 10 tables.
- Plusieurs commandes avec différents statuts.
- Quelques utilisateurs avec différents rôles.
- Des paiements et des mouvements de stock fictifs.

Les données doivent être clairement identifiées comme des données de démonstration.

# 14. ARCHITECTURE DU PROJET

Organise le code de manière professionnelle et évolutive.

Sépare clairement :
- core/
- config/
- data/
- domain/
- presentation/
- features/

Chaque fonctionnalité doit avoir une organisation cohérente.

Évite :
- Les fichiers contenant trop de responsabilités.
- Les widgets gigantesques.
- La duplication de code.
- Les données codées en dur dans les interfaces.
- Les dépendances circulaires.
- Les mauvaises pratiques Flutter.

# 15. EXIGENCES DE QUALITÉ

Le projet doit respecter les exigences suivantes :

- Code propre, lisible et commenté lorsque nécessaire.
- Respect des conventions Dart et Flutter.
- Validation des formulaires.
- Gestion des exceptions.
- Gestion des états de chargement et d'erreur.
- Séparation entre logique métier et interface.
- Persistance réelle des données locales.
- Navigation fonctionnelle.
- Contrôle des permissions selon les rôles.
- Aucune fonctionnalité représentée uniquement par un bouton décoratif.
- Tests des principales logiques métier.
- Aucun écran vide ou incomplet.

# 16. MÉTHODE DE DÉVELOPPEMENT

Ne génère pas tout le projet dans un seul fichier.

Procède méthodiquement :

1. Analyse les besoins et définis l'architecture.
2. Présente l'arborescence complète du projet.
3. Configure les dépendances.
4. Crée la base de données et les modèles.
5. Développe les fonctionnalités progressivement.
6. Connecte chaque interface à sa logique métier.
7. Ajoute les données de démonstration.
8. Implémente la navigation et les permissions.
9. Effectue les tests.
10. Corrige toutes les erreurs de compilation et d'exécution.

Après chaque grande étape :
- Vérifie la cohérence du code.
- Vérifie les imports.
- Vérifie les dépendances.
- Vérifie le fonctionnement des fonctionnalités.
- Ne laisse pas de TODO ou de fonctionnalités fictives présentées comme terminées.

Ne remplace jamais un fichier existant sans analyser son contenu et préserver les fonctionnalités déjà développées.

# 17. LIVRABLE FINAL

Je veux obtenir une application Flutter complète, fonctionnelle, bien structurée et prête à être testée.

Fournis :
- L'ensemble du code source.
- L'architecture du projet.
- La base de données initialisée.
- Les données de démonstration.
- Les instructions d'installation.
- Les commandes pour lancer l'application.
- Les identifiants de connexion de démonstration pour chaque rôle.
- Une documentation expliquant le fonctionnement des principaux modules.

**CONSIGNE FINALE :**

Agis comme un véritable développeur senior responsable de la livraison du projet. Privilégie la qualité, la cohérence et le fonctionnement réel plutôt que la quantité de code générée.

Commence par analyser le projet et présenter l'architecture proposée. Ensuite, développe-le progressivement en vérifiant chaque étape avant de passer à la suivante.