# 🆘 Guide de dépannage XAMPP MySQL

## Lire les logs d'erreur MySQL

Le fichier log se trouve dans le dossier `data/` de XAMPP :

```
Windows : C:\xampp\mysql\data\<nom-pc>.err
Linux   : /opt/lampp/mysql/data/<nom-pc>.err
Mac     : /Applications/XAMPP/mysql/data/<nom-pc>.err
```

Ouvrez ce fichier et cherchez les lignes `[ERROR]`.

---

## Cas fréquents

### ❌ Port 3306 bloqué par un autre service

**Symptôme :** MySQL démarre puis s'arrête immédiatement.

**Solution manuelle (Windows) :**
```cmd
# En CMD Administrateur
netstat -ano | findstr :3306
taskkill /PID <PID_trouvé> /F
```

Ou changez le port MySQL dans `C:\xampp\mysql\bin\my.ini` :
```ini
[mysqld]
port = 3307
```
Et dans `C:\xampp\phpMyAdmin\config.inc.php` :
```php
$cfg['Servers'][$i]['port'] = '3307';
```

---

### ❌ ibdata1 ou ib_logfile corrompus

**Symptôme :** `InnoDB: Log file ./ib_logfile0 is of different size`

**Solution :**
```bash
# Arrêtez XAMPP complètement
# Supprimez ces fichiers dans data/
rm C:\xampp\mysql\data\ib_logfile0
rm C:\xampp\mysql\data\ib_logfile1
# Redémarrez MySQL
```

---

### ❌ Dossier data/ corrompu entièrement

**Solution :**
1. Sauvegardez `C:\xampp\mysql\data\` vers un autre endroit
2. Copiez le contenu de `C:\xampp\mysql\backup\` vers `C:\xampp\mysql\data\`
3. Recopiez vos dossiers de bases de données personnelles depuis la sauvegarde

---

### ❌ Windows Defender bloque mysqld.exe

**Solution :**
- Ouvrez Windows Defender → Protection contre les virus
- Exclusions → Ajouter → Dossier → `C:\xampp\`

---

### ❌ MySQL Service Windows en conflit

**Symptôme :** Un service MySQL (non XAMPP) tourne déjà.

```cmd
# En CMD Administrateur
net stop MySQL
sc delete MySQL
```

---

## Réinstallation propre de MySQL dans XAMPP

Si rien ne fonctionne :

1. Sauvegardez vos BDD : copiez chaque sous-dossier de `data/` (sauf `mysql/`, `performance_schema/`, `phpmyadmin/`)
2. Désinstallez XAMPP
3. Réinstallez XAMPP depuis https://www.apachefriends.org
4. Restaurez vos BDD dans le nouveau `data/`

---

## Ressources utiles

- [Forum ApacheFriends](https://community.apachefriends.org/)
- [Documentation MySQL 5.x](https://dev.mysql.com/doc/refman/5.7/en/)
