#! /bin/bash -v
BASE_URL=/e440 myst build --html
cp -r static/data _build/html
rm -r site/*
cp -a _build/html/* site/.


