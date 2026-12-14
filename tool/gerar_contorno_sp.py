#!/usr/bin/env python3
"""Gera lib/domain/sao_paulo_outline.dart com a malha do IBGE."""
import json
import pathlib
import urllib.request

# A malha "minima" deixa a cidade de Praia Grande no mar.
URL = (
    "https://servicodados.ibge.gov.br/api/v3/malhas/estados/35"
    "?formato=application/vnd.geo%2Bjson&qualidade=intermediaria"
)
DESTINO = (
    pathlib.Path(__file__).parent.parent / "lib/domain/sao_paulo_outline.dart"
)

with urllib.request.urlopen(URL, timeout=60) as resposta:
    geometria = json.load(resposta)["features"][0]["geometry"]
assert geometria["type"] == "MultiPolygon", geometria["type"]

linhas = [
    "// Gerado por tool/gerar_contorno_sp.py. Não edite.",
    "import 'place.dart';",
    "",
    "const saoPauloOutline = [",
]
for poligono in geometria["coordinates"]:
    assert len(poligono) == 1, "o contorno não tem buracos"
    linhas.append("  [")
    linhas += [f"    GeoPoint({lat}, {lon})," for lon, lat in poligono[0]]
    linhas.append("  ],")
linhas.append("];")
DESTINO.write_text("\n".join(linhas) + "\n", encoding="utf-8")
