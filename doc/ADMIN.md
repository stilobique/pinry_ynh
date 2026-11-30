### Accounts

Pinry accounts are **separate from YunoHost accounts** (no LDAP/SSO integration). An administrator account named after the YunoHost user chosen at install time was created with the password given during installation.

Additional accounts can be created from the Django admin interface at `https://__DOMAIN__/admin/`, or by the users themselves if registration is enabled in the app's config panel.

### Configuration

The config panel lets you choose whether anonymous visitors can browse pins and whether new accounts can be registered. The settings file `__INSTALL_DIR__/pinry/settings/yunohost.py` is regenerated on every upgrade: do not edit it by hand.

### Files

- Uploaded images: `__DATA_DIR__/media`
- Logs: `/var/log/__APP__/__APP__.log`

### Browser extension

Pinry's browser extensions (Firefox / Chrome) need the URL `https://__DOMAIN__` and an API token, available in your Pinry profile. If the app is not public in YunoHost permissions, the extension will be blocked by the YunoHost portal.
