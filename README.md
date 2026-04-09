# Pop Salon

Pop Salon est un projet de logiciel de gestion pour **salons de coiffure indépendants**, pensé d’abord pour les **coiffeuses propriétaires qui travaillent seules**.

Le projet part d’un constat simple : les outils génériques de prise de rendez-vous représentent mal la réalité d’un salon de coiffure, notamment lorsque la durée dépend de la cliente, du service et des temps de pause liés à la coloration.

## Objectif du projet

Le POC vise à construire une première version centrée sur la **gestion des rendez-vous** :

- demandes de rendez-vous plus fluides ;
- durées par cliente et par service ;
- confirmations plus claires ;
- rappels automatiques ;
- meilleure prise en charge des cas de coloration et des plages parallèles.

Les modules d’inventaire, de tarification, de facturation et de comptabilité sont envisagés dans des phases ultérieures.

## Documentation

- Toute la documentation de développement se retrouve sous `design-artifacts/`

## Statut

Projet en phase de cadrage / exploration produit.

## Principes du projet

- simplicité avant sophistication ;
- réalité métier avant agenda générique ;
- rapidité d’usage avant richesse fonctionnelle ;
- conformité avant bricolage comptable douteux.

## Nom du projet

- **Owner GitHub** : `popforge`
- **Produit** : **Pop Salon**
- **Repository** : `pop-salon`


## Comment contribuer
1. Exécute l'installation des hooks si nécessaire, crée la branche à partir du numéro d'issue,
et génère le fichier CHG dans la nouvelle branche.
```powershell
.\scripts\start-change.ps1 -IssueNumber 1 -Repo popforge/pop-salon -UseIssueTitle
# ou sans récupération du titre GitHub :
.\scripts\start-change.ps1 -IssueNumber 1
```
2. Modifier le code (ajouter `change_id` dans chaque fichier) et committer
```powershell
git add <files>
git commit -m "CHG-YYYYMMDD-NN: courte description"
```
3. Valider localement, push & PR
```powershell
.\tools\validate-change-metadata.ps1
git push -u origin HEAD
```
Dans la PR : référencez l'issue et le CHG (ex. `Fixes #1`, lien vers le fichier CHG).