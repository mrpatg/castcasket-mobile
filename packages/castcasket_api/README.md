# castcasket_api

Pure-Dart typed client for https://castcasket.com/openapi.json (v1).

Models are lenient (unknown fields ignored, missing fields defaulted) because
v1 can add fields at any time. `TitlePage.raw` keeps the full response for
fields not modelled yet.
