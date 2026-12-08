#! /bin/bash -v
rsync -avz --delete _build/html/ dashjov:/home/jovyan/repos/e440web/site/
