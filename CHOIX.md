# Choix pour verdict-api
## Le dockerfile multi-stage pour l'api

### Choix de l'image de base

Pour le premier stage de du build, je développe sur mon pc avec python 3.13, j'ai donc tester l'application et cela à fonctionner sans passer par docker. J'ai alors essayé naïvement de faire fonctionner sur une image lourde et pas optimisée et les dépendances fonctionnait. Mon objectif est d'avoir une image légère donc je me suis orienté vers : [__python:3.13-slim__](https://hub.docker.com/_/python)

J'ai testé dans un premeir temps en faisant tourner la base de donnée vectoriel sur un container avec:
```{bash}
docker run -d --mount type=volume,src=qdrant_storage,dst=/qdrant/storage --name qdrant -p 6333:6333 qdrant/qdrant:v1.18.2
```
On cherche également à simuler deux variables d'environnement (un secret et l'url vers la base vectoriel)
Poour cette dernière, on sait que je redirige le port 6333 de l'host vers celui où est exposé l'api de la bdd. On peut donc directement déposer ces deux variables (Oui je suis sur windows :( )
et puis on lance la commande après avoir synchronisé les dépendances avec __uv sync --dev__:
```
>$Env:VERDICT_API_KEY="MyKeyTest" 
>$Env:QDRANT_URL="http://localhost:6333" 

>uv run uvicorn app.main:app --host 0.0.0.0 --port 8000
```
