# Labo cloud sur VPS

Un serveur Linux public, sécurisé, supervisé et sauvegardé, qui héberge un outil de tickets, une plateforme d'automatisation et un agent IA. Je l'ai monté en décembre 2026 pour pratiquer l'administration cloud sur un vrai serveur, exposé à de vrais robots et à de vraies pannes.

**En résumé**

- Un seul accès d'administration : SSH par clé, une clé par appareil.
- Les outils d'administration sont invisibles depuis internet.
- Une panne déclenche une alerte sur mon téléphone en moins de 2 minutes (testé en arrêtant un service).
- Sauvegarde chiffrée chaque nuit, avec une restauration testée : 1 181 fichiers et dossiers récupérés.

## Architecture

```mermaid
flowchart TB
    visiteur["Visiteur"]
    admin["Administrateur<br/>PC et téléphone"]

    subgraph vps["VPS Ubuntu 24.04 : UFW et fail2ban"]
        caddy["Caddy<br/>HTTPS automatique"]
        ssh["SSH<br/>clé obligatoire"]
        wg["WireGuard<br/>VPN"]
        subgraph public["Publié en HTTPS"]
            glpi["GLPI<br/>tickets et inventaire"]
            ntfy["ntfy<br/>notifications"]
        end
        subgraph prive["Accès privé seulement"]
            kuma["Uptime Kuma<br/>supervision"]
            n8n["n8n<br/>automatisation"]
            agent["OpenClaw<br/>agent IA"]
        end
        db[("MySQL<br/>réseau interne")]
        restic["restic<br/>sauvegarde chiffrée"]
    end

    visiteur -->|"443"| caddy
    caddy --> glpi
    caddy --> ntfy
    glpi --> db
    admin --> wg
    admin --> ssh
    wg --> kuma
    wg --> n8n
    ssh -->|"tunnel"| agent
    kuma -->|"alerte"| ntfy
    ntfy -->|"notification"| admin
    restic -->|"copie hors serveur"| admin
```

## Ce que j'ai mis en place

| Étape | Outil | Problème réglé |
|---|---|---|
| 1. Sécurisation | SSH, UFW, fail2ban | Un serveur public est attaqué par des robots en permanence |
| 2. Conteneurs | Docker Compose | Isoler chaque application et la réinstaller facilement |
| 3. Reverse proxy | Caddy | Un seul point d'entrée web, certificats renouvelés tout seuls |
| 4. VPN | WireGuard | Administrer sans rien exposer |
| 5. Tickets | GLPI et MySQL | Suivre les demandes et le matériel |
| 6. Supervision | Uptime Kuma et ntfy | Savoir qu'un service est tombé avant les utilisateurs |
| 7. Sauvegardes | restic | Récupérer après une panne ou une erreur |
| 8. Automatisation | n8n | Recevoir un rapport quotidien sans intervention |
| 9. Agent IA | OpenClaw | Héberger un assistant dans un cadre contrôlé |

## Choix de sécurité

- **Pas de mot de passe SSH, pas de connexion root.** Un appareil perdu se révoque en supprimant sa ligne dans `authorized_keys`.
- **Les outils d'administration n'écoutent pas sur l'adresse publique.** Uptime Kuma et n8n sont liés à l'adresse du VPN, l'agent IA à `127.0.0.1`.
- **La base de données n'a aucun port publié.** Seul GLPI peut la joindre, par un réseau Docker interne.
- **Les comptes par défaut de GLPI sont désactivés**, et ntfy refuse tout accès non déclaré.
- **L'agent IA est limité** : conteneur séparé, accord demandé avant une commande, un seul compte Telegram autorisé, aucune donnée professionnelle.

## Pannes rencontrées et résolues

### Le VPN ne répondait pas

- **Symptôme** : tunnel actif côté client, aucun ping.
- **Diagnostic** : pare-feu du serveur correct, puis `tcpdump` sur la carte réseau. Aucun paquet n'arrivait. Pas de pare-feu chez l'hébergeur non plus. Il restait l'opérateur mobile.
- **Solution** : WireGuard déplacé du port UDP 51820 vers UDP 443. Le tunnel a répondu aussitôt, et l'ancien port a été refermé.

### L'export de la base affichait une erreur

- **Symptôme** : `mysqldump` réclamait le droit `PROCESS`.
- **Diagnostic** : depuis MySQL 8, l'outil lit aussi les tablespaces, inutiles pour restaurer GLPI.
- **Solution** : option `--no-tablespaces`, plutôt que d'augmenter les droits du compte.

### Une application se serait ouverte sur internet

- **Constat** : la configuration par défaut d'OpenClaw publie trois ports sur toutes les interfaces, et Docker peut contourner UFW.
- **Solution** : ports liés à `127.0.0.1` avant l'installation, contrôle avec `docker ps`, accès par tunnel SSH.

### L'agent IA ne répondait plus

- **Diagnostic** : réseau testé avec `curl`, mémoire et processeur vérifiés, puis appel direct au fournisseur sans passer par l'agent. Réponse : erreur 503, service surchargé.
- **Solution** : changement de modèle, avec un modèle de secours.

## Sauvegarde et restauration

Chaque nuit à 3 h, un script exporte la base, chiffre les données avec restic et garde 7 jours et 4 semaines d'historique. Une copie est récupérée sur mon PC.

Test de restauration effectué dans un dossier séparé :

1. Restauration de la dernière sauvegarde.
2. Contrôle des dossiers de chaque application.
3. Contrôle de l'export SQL, terminé par `Dump completed`.

Le script est dans [`exemples/sauvegarde-labo.sh`](exemples/sauvegarde-labo.sh).

## Limites connues

- Les sous-domaines sont provisoires, le labo n'a pas encore son propre nom de domaine.
- La copie hors serveur dépend de mon PC. La suite logique est un stockage distant automatique.
- L'installation est documentée, mais pas encore automatisée avec Ansible.

## Méthode

J'ai réalisé ce labo avec l'aide d'un assistant IA pour les commandes et la documentation. J'ai exécuté chaque étape moi-même, testé les services et vérifié les résultats.

Les fichiers du dossier `exemples` sont des versions simplifiées. Adresses, noms d'utilisateurs et secrets ont été remplacés.
