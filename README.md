# 🛠️ xampp-mysql-fixer

Script bash intelligent pour diagnostiquer et réparer automatiquement les pannes MySQL dans XAMPP.

## 📋 Problèmes résolus

| Erreur XAMPP | Cause | Fix automatique |
|---|---|---|
| `MySQL shutdown unexpectedly` | Port 3306 bloqué | ✅ Tue le processus concurrent |
| `Error: MySQL shutdown unexpectedly` | Fichiers InnoDB corrompus | ✅ Supprime `ib_logfile*`, `mysql.pid` |
| MySQL ne démarre pas | Dossier `data/` corrompu | ✅ Sauvegarde + restauration |
| Erreur de permissions | Droits incorrects (Linux/Mac) | ✅ `chown` + `chmod 755` |
| `datadir` incorrect | `my.ini` mal configuré | ✅ Détection et alerte |

## 🖥️ Compatibilité

- ✅ **Windows** — Git Bash / WSL (lancez en Administrateur)
- ✅ **Linux** — `/opt/lampp`
- ✅ **macOS** — `/Applications/XAMPP`

## 🚀 Installation & Utilisation

```bash
# 1. Cloner le dépôt
git clone https://github.com/alphajoop/xampp-mysql-fixer.git
cd xampp-mysql-fixer

# 2. Rendre le script exécutable
chmod +x scripts/fix_xampp_mysql.sh

# 3. Lancer le script
bash scripts/fix_xampp_mysql.sh
```

> **Windows** : Ouvrez Git Bash **en tant qu'Administrateur** avant de lancer.

## 📁 Structure du projet

```
xampp-mysql-fixer/
├── scripts/
│   └── fix_xampp_mysql.sh   # Script principal
├── logs/                    # Logs générés automatiquement
├── docs/
│   └── TROUBLESHOOTING.md   # Guide de dépannage détaillé
├── .gitignore
└── README.md
```

## 📝 Ce que fait le script

1. **Détection automatique** de l'OS et du chemin XAMPP
2. **Port 3306** — vérifie si occupé et tue le processus concurrent
3. **Fichiers de verrou** — supprime `ib_logfile*`, `ibdata1.lock`, `mysql.pid`
4. **Dossier data/** — vérifie l'intégrité et restaure si nécessaire
5. **Permissions** — corrige `chown`/`chmod` (Linux/Mac)
6. **Configuration** — valide `my.ini` / `my.cnf`
7. **Démarrage** — tente de relancer MySQL et affiche un rapport

Chaque exécution génère un log horodaté dans `logs/`.

## 🆘 Si ça ne suffit pas

Consultez [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) pour les cas avancés.

## 📄 Licence

MIT — libre d'utilisation et de modification.
