# Choix pour verdict-api
## Le dockerfile multi-stage pour l'api

### Choix de l'image de base

Pour le premier stage de du build, je développe sur mon pc avec python 3.14, j'ai donc tester l'application et cela à fonctionner sans passer par docker. J'ai alors essayé naïvement de faire fonctionner sur une image lourde et pas optimisée et les dépendances fonctionnait. Mon objectif est d'avoir une image légère donc je me suis orienté vers : [__python:3.14-slim__](https://hub.docker.com/_/python)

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
```
Avec comme outut attendu: 
```
C:.../> docker_prod_Exam_BLAZEVIC> uv run uvicorn app.main:app --host 0.0.0.0 --port 8000 
INFO:     Started server process [6720]
INFO:     Waiting for application startup.
INFO verdict Chargement du modele d'embeddings 'sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2'...
INFO httpx HTTP Request: GET http://localhost:6333/collections "HTTP/1.1 200 OK"
INFO httpx HTTP Request: GET http://localhost:6333 "HTTP/1.1 200 OK"
C:\Users\miche\OneDrive\Documents\liora\docker_prod_Exam_BLAZEVIC\.venv\Lib\site-packages\qdrant_client\qdrant_remote.py:287: UserWarning: Qdrant client version 1.20.0 is incompatible with server version 1.18.2. Major versions should match and minor version difference must not exceed 1. Set check_compatibility=False to skip version check.
  show_warning(
INFO httpx HTTP Request: GET http://localhost:6333/collections/references/exists "HTTP/1.1 200 OK"
INFO httpx HTTP Request: POST http://localhost:6333/collections/references/points/count "HTTP/1.1 200 OK"
INFO verdict.classifier Collection deja peuplee (180 exemples) : pas de reindexation.
INFO verdict verdict-api prete, en ecoute sur le port 8000.
INFO:     Application startup complete.

C:..> curl.exe localhost:8000/health
{"status":"ok"}
```

On peut alors lancer les tests depuis ma machine et cela fonctionne:

```
C:\...> pytest .\tests\

============================================================
verdict-api : rapport de tests du 2026-12-08 09:38:28
API testée : http://localhost:8000
============================================================
[SUCCESS] tests/test_api.py::test_health
[SUCCESS] tests/test_api.py::test_classify_requires_api_key
[SUCCESS] tests/test_api.py::test_classify_positive
[SUCCESS] tests/test_api.py::test_classify_negative
[SUCCESS] tests/test_api.py::test_classify_response_shape
[SUCCESS] tests/test_api.py::test_batch_preserves_order
[SUCCESS] tests/test_api.py::test_input_validation
------------------------------------------------------------
Résumé : 7 réussi(s), 0 échoué(s), 0 ignoré(s)
```


# A faire : 
Voir comment sauvegarder les logs  [ici](/Users/miche/.cache/huggingface/fastembed)
On fait un copy lors de la construction de l'image s'il ne sont pas présent dans mon cache propre. 
On construit l'image pmultistage avec création d'uv puis build tout simplement 


Voir si le test se fait dans la le compose avec un profile mais sinon comment bien l'embarquer ? Ptt faire un github action de la construction et finalement un compose final ! donc compose construction avec le tag qui va bien si ca passe les règles et cela fait tout ! 


## Liste des commandes à lancer

  - docker run --rm -d --name qdrant --network testnet --mount type=volume,src=qdrant-storage,dst=/qdrant/storage qdrant/qdrant:v1.18.2

  Le but ici est juste de lancer qdrant avec un réseau testnet, un montage type volume pour garder les données et on lui donne un nom pour qu'on puisse le retoruver sur le meme network avec dns

   - docker run -it --name verdict --network testnet -e QDRANT_URL=http://qdrant:6333 --mount type=volume,src=hf-cache,dst=/home/appuser/.cache/huggingface -p 8000:8000 --entrypoint bash tes:a 

  On lance ensuite un docker qui vient lancer notre image avant de faire le compose et voir ce qui pourrait fonctionner. Ce que je tiens à préciser c'est que fastembed enregistre le modèle dans /tmp/fastembed. J'ai forcé avec une variable d'environnement et maintenant, une fois que c'est téléchargé une fois, cela va dans le volume hf-cache
  Il est alors possible de le mettre sur le directory dans __/embedder__ et est copié au bon endroit


  



## TEST