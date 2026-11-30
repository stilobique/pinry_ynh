### Comptes

Les comptes Pinry sont **distincts des comptes YunoHost** (pas d'intégration LDAP/SSO). Un compte administrateur portant le nom de l'utilisateur YunoHost choisi à l'installation a été créé avec le mot de passe saisi lors de l'installation.

D'autres comptes peuvent être créés depuis l'interface d'administration Django `https://__DOMAIN__/admin/`, ou par les utilisateurs eux-mêmes si l'inscription est activée dans le panneau de configuration de l'app.

### Configuration

Le panneau de configuration permet de choisir si les visiteurs anonymes peuvent parcourir les épingles et si de nouveaux comptes peuvent être créés. Le fichier `__INSTALL_DIR__/pinry/settings/yunohost.py` est regénéré à chaque mise à jour : ne le modifiez pas à la main.

### Fichiers

- Images téléversées : `__DATA_DIR__/media`
- Journaux : `/var/log/__APP__/__APP__.log`

### Extension de navigateur

Les extensions de navigateur Pinry (Firefox / Chrome) demandent l'URL `https://__DOMAIN__` et un jeton d'API, disponible dans votre profil Pinry. Si l'app n'est pas publique dans les permissions YunoHost, l'extension sera bloquée par le portail YunoHost.
