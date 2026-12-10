# Choix pour verdict-api
## Le dockerfile multi-stage pour l'api

### Choix de l'image de base

Pour le premier stage de du build, je développe sur mon pc avec python 3.14, j'ai donc tester l'application et cela à fonctionner sans passer par docker. J'ai alors essayé naïvement de faire fonctionner sur une image lourde et pas optimisée et les dépendances fonctionnait. Mon objectif est d'avoir une image légère donc je me suis orienté vers : [__python:3.14-slim__](https://hub.docker.com/_/python)


ERRATUM FAIT exprès de garder ce que j'ai dit au dessus


Le choix de la l'image est dans un premier temps python3.12 avec slim trixie car c'est une annoncé sans vulnérabilité. 
```
FROM python:3.12-slim-trixie AS build

FROM python:3.12-slim-trixie AS final
```

### Ebiter compilation de uv
````
COPY --from=ghcr.io/astral-sh/uv:0.9.2 /uv /bin/uv
```

On récupère ce qui st déjà dans l'image officiel de uv pour avoir une version déjà compilé.
Cela va nous permettre de syncrhoniser avec le fichier uv.lock et pouvoir reproduire "presque" exactement ce qu'on a en dev

### cache/Volume mount
```
PATH="/app/.venv/bin:$PATH" \
HF_HOME=/home/appuser/.cache/huggingface \
FASTEMBED_CACHE_PATH=/home/appuser/.cache/huggingface/fastembed
```
On ajoute ces trois variables d'environnement afin de permettre d'é&viter le retéléchargement des modèles une fois le conteneur lancé (s'il down et se rallume, il sera attaché au meme volume (voir dans le compose.yaml))
On copie deux fois depuis un cache dans la première étape du Dockerfile et notamment la deuxieme fois sert ne pas téélcharger deux fois les dépendances de l'env avec import dépednances puis création du package code

### HEALTHCHECK

On fait un healthchekc pour que l'applciation puisse s'éteindre si l'api ne répond pas à son endpoint health

### Entrypoint en exec

```
ENTRYPOINT ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```
Ici l'exec est plus pertinent comme format qu'une ligne de commande

## Compose 

### Creation des volumes 

Trois volumes sont montés : 
  - __hf-cache__ : pour les caches des modèles téléchargés sur hugging face 
  - __qdrant-storage__ : pour persister la base de données des reférences 
  - __reports-test__ : pour sauvegarder les rapports de tests générer quand le compso est lancé en profile run-testgti

### Secrets 
  Il existe un seul secret verdict_api_key qui sera loadé par un fichier. 

### Variables d'environnement

Toutes les variables dépendnent d'un env-file qui sera appeler dans le compose up. Je laisse la possibilité de changer le model, la dimension et le nombre de voisin retrouner. Il y a
biensur l'URL QDRANT et avec des valeurs par défault 

### Autres remarques :

  - Le network est automatiquement créé avec le compose 
  - Les différents depends_on pour une condition de démarrage des conteneur avec un service healthy et définition (si pas dans l'image) dans le healthcheck 
  - Le conteneur de tests est construit avec son propre docker file et son propre contexte, il utilise naivement une image python3.14 et pip install seulement ce dont il al besoin

## Docker-ci.yml

On s'intéresse maintenant aux choix pour la CI 

On crée une ci qui se lance seulement quand on pousse sur la main 
On autorise le runner a écrire et lire 

Le choix ici est de construire une première fois l'image (mais on ne la lance pas, on la tag par quelque chose qu'on connait)

On vient checker si le fichier avec l'api key est dans le code et si non , on créé à la volé un fichier .myapikey avec une key naive "testapikey" 

On vient up le compose en précisant les variables d'nevironnement ave un --env-file et en profile run-test
On ajoute --abort-on-container-exit --exit-code-from test-api pour que si un docker tombe, tout tombe et que les tests sont renvoyés par erreur dans le meme terminal que du docker compos 

si c'est validé on lance le scan avec trivy avec une severity high & critical

On vient recupérer les infos pour le garder en dans le registry !! 

=>>> Voici des images jsutifiant du bon fonctionnement sur ma machine:

![CI validée](./assets/images/ci-passed.png)

On voit bien le téléchargement dans le repositiries d'image de conteneur dans Github:

![CI validée](./assets/images/images-saved.png)

# Remarques : 

 - on pourrait améliorer le versionning 
 - ATTENTION j'ai pas mal galéré avec la notion de fair eun compose qui peut tester et également construire l'applicative. Pour un docker de prod on ne reconstruirait pas du tout l'image, j'en suis bien conscient
 - Toutes les notions de get les reports, les mettres dans des artefacts etc
 - le temps dispo pour faire ce projet m'était un peu courte donc je sais que pas mal de points sont à améliorer mais je suis preneur de point d'attention
