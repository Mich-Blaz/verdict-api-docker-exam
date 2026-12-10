# Choix pour verdict-api
## Le dockerfile multi-stage pour l'api

### Choix de l'image de base

Pour le premier stage de du build, je développe sur mon pc avec python 3.14, j'ai donc tester l'application et cela à fonctionner sans passer par docker. J'ai alors essayé naïvement de faire fonctionner sur une image lourde et pas optimisée et les dépendances fonctionnait. Mon objectif est d'avoir une image légère donc je me suis orienté vers : [__python:3.14-slim__](https://hub.docker.com/_/python)




  



## TEST